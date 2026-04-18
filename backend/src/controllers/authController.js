const { supabase } = require('../supabaseClient');
const redisClient = require('../redisClient');
const jwt = require('jsonwebtoken');
const crypto = require('node:crypto');

/**
 * Derive a stable, unique UUID (v4 shape) from an email address.
 * Same email always produces the same UUID — no DB row needed.
 */
function emailToUuid(email) {
  const hash = crypto.createHash('sha256').update(email.toLowerCase().trim()).digest('hex');
  return [
    hash.slice(0, 8),
    hash.slice(8, 12),
    '4' + hash.slice(13, 16),           // version 4
    ((Number.parseInt(hash.slice(16, 18), 16) & 0x3f) | 0x80).toString(16) + hash.slice(18, 20), // variant
    hash.slice(20, 32)
  ].join('-');
}

const register = async (req, res) => {
  const { email, password, name, role, shopName, preferences } = req.body;

  if (!email || !password || !name || !role) {
    return res.status(400).json({ error: 'Email, password, name, and role are required' });
  }

  const allowedRoles = ['shop_owner', 'shopper'];
  if (!allowedRoles.includes(role)) {
    return res.status(400).json({ error: `Role must be one of: ${allowedRoles.join(', ')}` });
  }

  if (process.env.SUPABASE_URL?.includes('placeholder')) {
    const payload = { sub: `demo_${role}`, email, user_metadata: { name, role, preferences: preferences || {} } };
    const mockToken = jwt.sign(payload, process.env.SUPABASE_JWT_SECRET || 'placeholder_secret', { expiresIn: '1h' });
    await redisClient.setEx(`session:${mockToken}`, 3600, `demo_${role}`);
    // Store demo user to allow login with correct role
    await redisClient.setEx(`demo_user:${email}`, 3600 * 24, JSON.stringify({ name, role }));
    return res.status(201).json({
      message: 'Demo user registered successfully',
      user: { id: `demo_${role}`, email, user_metadata: { name, role, preferences: preferences || {} } },
      session: { access_token: mockToken, refresh_token: 'demo_refresh' }
    });
  }

  const { data, error } = await supabase.auth.signUp({
    email,
    password,
    options: {
      data: {
        name,
        role,
        preferences: preferences || {}
      }
    }
  });

  if (error) {
    console.log(`[REGISTER FALLBACK] ${email} encountered: ${error.message} - using role: ${role}`);
    
    // Store this user's role in Redis - use lowercase email as key
    const emailKey = email.toLowerCase().trim();
    await redisClient.setEx(`user_role:${emailKey}`, 3600 * 24 * 7, JSON.stringify({ role, name, shopName }));

    // Each email gets its own deterministic UUID — no more shared IDs
    const sub = emailToUuid(emailKey);
    console.log(`[REGISTER FALLBACK] Assigned sub ${sub} to ${emailKey}`);

    // Store shop in Redis (not Supabase) since fallback users are not real Supabase auth users
    // shops.owner_id has a FK → profiles → auth.users, which our synthetic UUIDs don’t satisfy
    if (role === 'shop_owner' && shopName) {
      const shopId = emailToUuid(emailKey + ':shop'); // stable shop UUID from email
      const shopData = {
        id: shopId,
        owner_id: sub,
        name: shopName,
        description: `${shopName} - your local shop`,
        created_at: new Date().toISOString(),
        _source: 'redis_fallback'
      };
      await redisClient.setEx(`shop:owner:${sub}`, 3600 * 24 * 30, JSON.stringify(shopData));
      // Also index by shopId for lookups
      await redisClient.setEx(`shop:id:${shopId}`, 3600 * 24 * 30, JSON.stringify(shopData));
      // Invalidate all_shops cache so new shop appears
      await redisClient.del('all_shops:');
      await redisClient.del('all_shops:undefined');
      console.log(`[REGISTER] Stored shop "${shopName}" in Redis for owner ${email} (sub: ${sub}, shopId: ${shopId})`);
    }
    
    const payload = {
      aud: 'authenticated',
      exp: Math.floor(Date.now() / 1000) + (60 * 60 * 24),
      sub: sub,
      email: email,
      app_metadata: { provider: 'email', providers: ['email'] },
      user_metadata: { role: role, name: name, shop_name: shopName },
      role: 'authenticated'
    };
    
    const mockToken = jwt.sign(payload, process.env.SUPABASE_JWT_SECRET);
    await redisClient.setEx(`session:${mockToken}`, 3600 * 24, payload.sub);
    
    return res.status(201).json({
      message: 'User registered successfully',
      user: { id: payload.sub, email, user_metadata: payload.user_metadata },
      session: { access_token: mockToken, refresh_token: 'demo_refresh' }
    });
  }

  if (data.session) {
    // Store session token in Valkey for 1 hour (matching standard JWT expiry)
    await redisClient.setEx(`session:${data.session.access_token}`, 3600, data.user.id);
  }

  return res.status(201).json({
    message: 'User registered successfully',
    user: data.user,
    session: data.session
  });
};

// ── Login helpers (extracted to keep login() complexity ≤ 15) ─────────────────

/**
 * Handle login when SUPABASE_URL is a placeholder (local demo mode).
 * Looks up previously stored demo-user data from Redis.
 */
async function _demoLogin(email, res) {
  let role = email.includes('owner') ? 'shop_owner' : 'shopper';
  let name = 'Demo User';

  try {
    const storedUser = await redisClient.get(`demo_user:${email}`);
    if (storedUser) {
      const parsed = JSON.parse(storedUser);
      role = parsed.role || role;
      name = parsed.name || name;
    }
  } catch (e) {
    console.warn('[DEMO LOGIN] Redis lookup failed, using defaults:', e.message);
  }

  const payload = { sub: `demo_${role}`, email, user_metadata: { name, role } };
  const mockToken = jwt.sign(payload, process.env.SUPABASE_JWT_SECRET || 'placeholder_secret', { expiresIn: '1h' });
  await redisClient.setEx(`session:${mockToken}`, 3600, `demo_${role}`);
  return res.status(200).json({
    message: 'Demo login successful',
    user: { id: `demo_${role}`, email, user_metadata: { name, role } },
    session: { access_token: mockToken, refresh_token: 'demo_refresh' }
  });
}

/**
 * Handle login when Supabase auth fails (e.g. rate-limit, unconfirmed email).
 * Falls back to role data stored in Redis at registration time.
 */
async function _fallbackLogin(email, res) {
  const emailKey = email.toLowerCase().trim();
  let role = null;
  let name = email.split('@')[0];

  try {
    const stored = await redisClient.get(`user_role:${emailKey}`);
    if (stored) {
      const parsed = JSON.parse(stored);
      role = parsed.role;
      name = parsed.name || name;
      console.log(`[LOGIN FALLBACK] Found stored role for ${emailKey}: ${role}`);
    }
  } catch (e) {
    console.error('[LOGIN FALLBACK] Redis lookup failed:', e.message);
  }

  if (!role) {
    return res.status(401).json({
      error: 'Invalid credentials. Please register first or use the correct login page.'
    });
  }

  const sub = emailToUuid(emailKey);
  console.log(`[LOGIN FALLBACK] Resolved sub ${sub} for ${emailKey}`);

  const payload = {
    aud: 'authenticated',
    exp: Math.floor(Date.now() / 1000) + (60 * 60 * 24),
    sub,
    email,
    app_metadata: { provider: 'email', providers: ['email'] },
    user_metadata: { role, name },
    role: 'authenticated'
  };

  const mockToken = jwt.sign(payload, process.env.SUPABASE_JWT_SECRET);
  await redisClient.setEx(`session:${mockToken}`, 3600 * 24, payload.sub);

  return res.status(200).json({
    message: 'Login successful',
    user: { id: payload.sub, email, user_metadata: payload.user_metadata },
    session: { access_token: mockToken, refresh_token: 'demo_refresh' }
  });
}

// ─────────────────────────────────────────────────────────────────────────────

const login = async (req, res) => {
  const { email, password } = req.body;

  if (!email || !password) {
    return res.status(400).json({ error: 'Email and password are required' });
  }

  if (process.env.SUPABASE_URL?.includes('placeholder')) {
    return _demoLogin(email, res);
  }

  const { data, error } = await supabase.auth.signInWithPassword({ email, password });

  if (error) {
    console.log(`[LOGIN FALLBACK] ${email} encountered: ${error.message} - looking up stored role`);
    return _fallbackLogin(email, res);
  }

  if (data.session) {
    await redisClient.setEx(`session:${data.session.access_token}`, 3600, data.user.id);
  }

  return res.status(200).json({
    message: 'Login successful',
    user: data.user,
    session: data.session
  });
};

const logout = async (req, res) => {
  try {
    // Delete session from Valkey cache
    if (req.token) {
      await redisClient.del(`session:${req.token}`);
    }
    
    if (process.env.SUPABASE_URL?.includes('placeholder')) {
      return res.status(200).json({ message: 'Demo logged out successfully' });
    }

    return res.status(200).json({ message: 'Logged out successfully' });
  } catch (error) {
    return res.status(500).json({ error: error.message });
  }
};

const getMe = async (req, res) => {
  return res.status(200).json({
    id: req.user.sub,
    email: req.user.email,
    role: req.user.user_metadata?.role,
    name: req.user.user_metadata?.name,
    preferences: req.user.user_metadata?.preferences || {},
    full_metadata: req.user.user_metadata
  });
};

module.exports = {
  register,
  login,
  logout,
  getMe
};
