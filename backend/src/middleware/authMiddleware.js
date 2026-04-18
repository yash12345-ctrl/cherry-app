const jwt = require('jsonwebtoken');
const redisClient = require('../redisClient');

const verifyToken = async (req, res, next) => {
  const authHeader = req.headers.authorization;
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    // Demo Mode Bypass
    if (process.env.SUPABASE_URL && process.env.SUPABASE_URL.includes('placeholder')) {
      req.user = { sub: 'guest-user-123', user_metadata: { role: 'shopper' } };
      return next();
    }
    return res.status(401).json({ error: 'Missing or invalid Authorization header' });
  }

  const token = authHeader.split(' ')[1];

  try {
    // Check if session exists in Valkey/Redis
    const isActive = await redisClient.get(`session:${token}`);
    if (!isActive) {
      return res.status(401).json({ error: 'Session expired or logged out' });
    }

    // Verify token using JWT secret securely
    const secret = process.env.SUPABASE_JWT_SECRET;
    if (!secret) {
      console.warn("SUPABASE_JWT_SECRET is missing");
      return res.status(500).json({ error: 'Server misconfiguration' });
    }

    try {
      const decoded = jwt.verify(token, secret);
      req.user = {
        sub: decoded.sub,
        email: decoded.email,
        user_metadata: decoded.user_metadata || {}
      };
      req.token = token;
      next();
    } catch (err) {
      return res.status(401).json({ error: 'Invalid or expired token' });
    }
  } catch (err) {
    return res.status(401).json({ error: 'Server error verifying token' });
  }
};

const requireRole = (roles) => {
  return (req, res, next) => {
    if (!req.user || !req.user.user_metadata || !req.user.user_metadata.role) {
      return res.status(403).json({ error: 'Access denied: No role assigned' });
    }
    
    if (!roles.includes(req.user.user_metadata.role)) {
      return res.status(403).json({ error: `Access denied: Requires one of roles: ${roles.join(', ')}` });
    }
    
    next();
  };
};

module.exports = {
  verifyToken,
  requireRole
};
