const { supabase, createScopedClient } = require('../supabaseClient');
const redisClient = require('../redisClient');

// Helper to invalidate cache and publish update
const publishStockUpdate = async (productId, newStock, shopId) => {
  // Invalidate per-shop cache as well as legacy global key
  await redisClient.set(`product:${productId}:stock`, newStock);
  await redisClient.del('products:all');
  if (shopId) await redisClient.del(`products:shop:${shopId}`);
  // Legacy key — kept for safety
  await redisClient.del('all_products');
  
  // Publish update via Pub/Sub
  await redisClient.publish('stock_updates', JSON.stringify({
    productId,
    newStock,
    timestamp: new Date().toISOString()
  }));
};

// GET /products - Returns products scoped to a shop.
// - Shop owners: auto-filtered to their own shop (requires token)
// - Shoppers / public: pass ?shop_id=<id> to get a specific shop's products
const getProducts = async (req, res) => {
  try {
    // Determine which shop to fetch products for
    let shopId = req.query.shop_id || null;

    // If the caller is an authenticated shop_owner, always use their shop.
    // First check Redis (fallback users), then Supabase (real Supabase auth users).
    if (req.user && req.user.user_metadata?.role === 'shop_owner') {
      if (!shopId) {
        // 1. Check Redis first (used for fallback/rate-limited registrations)
        const redisShop = await redisClient.get(`shop:owner:${req.user.sub}`);
        if (redisShop) {
          const parsed = JSON.parse(redisShop);
          shopId = parsed.id;
          console.log(`[GET_PRODUCTS] Found shop in Redis for owner ${req.user.sub}: ${shopId} ("${parsed.name}")`);
        } else {
          // 2. Fallback to Supabase (real Supabase auth users have shops there)
          const scopedClient = req.token ? createScopedClient(req.token) : supabase;
          const { data: shopData, error: shopError } = await scopedClient
            .from('shops')
            .select('id')
            .eq('owner_id', req.user.sub)
            .maybeSingle(); // maybeSingle() returns null (not error) when 0 rows found
          if (shopError) {
            console.warn(`[GET_PRODUCTS] Supabase shop lookup failed for ${req.user.sub}:`, shopError.message);
          }
          shopId = shopData?.id || null;
          console.log(`[GET_PRODUCTS] Supabase shop for owner ${req.user.sub}: ${shopId}`);
        }
      }
    }

    // Per-shop cache key so owners never share each other's inventory
    const cacheKey = shopId ? `products:shop:${shopId}` : 'products:all';

    const cachedProducts = await redisClient.get(cacheKey);
    if (cachedProducts) {
      return res.status(200).json(JSON.parse(cachedProducts));
    }

    // Check if using placeholder URL to avoid crashing for demo
    if (process.env.SUPABASE_URL && process.env.SUPABASE_URL.includes('placeholder')) {
      const mockData = [
        { 
          id: 'prod-1', 
          name: 'Fresh Apples', 
          category: 'Produce', 
          price: 2.99, 
          quantity: 50, 
          unit: 'kg', 
          stock_level: 50,
          created_at: new Date().toISOString()
        },
        { 
          id: 'prod-2', 
          name: 'Whole Milk', 
          category: 'Dairy', 
          price: 4.50, 
          quantity: 20, 
          unit: 'L', 
          stock_level: 20,
          created_at: new Date().toISOString()
        }
      ];
      await redisClient.setEx(cacheKey, 3600, JSON.stringify(mockData));
      return res.status(200).json(mockData);
    }

    // Use a scoped client so RLS is satisfied when fetching products too
    const dbClient = req.token ? createScopedClient(req.token) : supabase;
    let query = dbClient.from('products').select('*');
    if (shopId) {
      query = query.eq('shop_id', shopId);
    }
    const { data, error } = await query;
    
    if (error) throw error;

    const mappedData = data.map(p => ({
      id: p.id,
      name: p.name,
      category: p.category || 'General',
      quantity: p.stock_level || 0,
      unit: p.unit || 'pcs',
      price: parseFloat(p.price) || 0.0,
      image_url: p.image_url || null,
      low_stock_threshold: p.low_stock_threshold || 10,
      created_at: p.created_at
    }));

    // Save to per-shop cache for 1 hour
    if (mappedData) {
      await redisClient.setEx(cacheKey, 3600, JSON.stringify(mappedData));
    }

    return res.status(200).json(mappedData);
  } catch (error) {
    return res.status(500).json({ error: error.message });
  }
};

// POST /products - Add a new product (shop_owner only)
const addProduct = async (req, res) => {
  try {
    const { name, description, price, quantity, stock_level } = req.body;
    const finalStock = quantity !== undefined ? quantity : (stock_level || 0);
    const ownerSub = req.user.sub;

    // 1. Find the owner's shop — check Redis first (fallback users), then Supabase
    let shopId = null;
    let isRedisFallback = false;

    const redisShopRaw = await redisClient.get(`shop:owner:${ownerSub}`);
    if (redisShopRaw) {
      shopId = JSON.parse(redisShopRaw).id;
      isRedisFallback = true;
      console.log(`[ADD_PRODUCT] Using Redis shop ${shopId} for owner ${ownerSub}`);
    } else {
      // Real Supabase auth user — use authenticated client
      const { createClient } = require('@supabase/supabase-js');
      const authSupabase = createClient(process.env.SUPABASE_URL, process.env.SUPABASE_ANON_KEY, {
        global: { headers: { Authorization: `Bearer ${req.token}` } }
      });

      let { data: shopData } = await authSupabase
        .from('shops')
        .select('id')
        .eq('owner_id', ownerSub)
        .maybeSingle();

      if (!shopData) {
        // Auto-create shop in Supabase for real auth users
        const { data: newShop, error: createError } = await authSupabase
          .from('shops')
          .insert([{ 
            owner_id: ownerSub, 
            name: `${req.user.user_metadata?.name || 'My'} Fresh Shop`, 
            description: 'Auto-created fresh shop' 
          }])
          .select()
          .single();
          
        if (createError || !newShop) {
          return res.status(500).json({ error: 'Failed to create your shop automatically. Please try again.' });
        }
        shopData = newShop;
      }
      shopId = shopData.id;
    }

    if (!shopId) {
      return res.status(400).json({ error: 'No shop found for this owner. Please register your shop first.' });
    }

    // 2. For Redis fallback users: store product in Redis (not Supabase)
    if (isRedisFallback) {
      const productId = require('node:crypto').randomUUID();
      const newProduct = {
        id: productId,
        shop_id: shopId,
        name,
        description: description || '',
        price: parseFloat(price) || 0,
        stock_level: finalStock,
        category: 'General',
        unit: 'pcs',
        image_url: null,
        low_stock_threshold: 10,
        created_at: new Date().toISOString()
      };

      // Store product and append to shop's product list
      await redisClient.setEx(`product:${productId}`, 3600 * 24 * 30, JSON.stringify(newProduct));
      const existingList = await redisClient.get(`products:shop:${shopId}`);
      const productList = existingList ? JSON.parse(existingList) : [];
      productList.push(newProduct);
      await redisClient.setEx(`products:shop:${shopId}`, 3600 * 24 * 30, JSON.stringify(productList));

      console.log(`[ADD_PRODUCT] Stored product "${name}" in Redis for shop ${shopId}`);
      return res.status(201).json({ message: 'Product added successfully', data: newProduct });
    }

    // 3. For real Supabase users: insert into DB
    const { createClient } = require('@supabase/supabase-js');
    const authSupabase = createClient(process.env.SUPABASE_URL, process.env.SUPABASE_ANON_KEY, {
      global: { headers: { Authorization: `Bearer ${req.token}` } }
    });
    const { data, error } = await authSupabase
      .from('products')
      .insert([{ shop_id: shopId, name, description, price, stock_level: finalStock }])
      .select();

    if (error) throw error;
    
    const newProduct = data[0];
    
    // Map data for Flutter
    const mappedProduct = {
      id: newProduct.id,
      name: newProduct.name,
      category: 'General',
      quantity: newProduct.stock_level,
      unit: 'pcs',
      price: parseFloat(newProduct.price),
      image_url: newProduct.image_url || null,
      low_stock_threshold: newProduct.low_stock_threshold || 10,
      created_at: newProduct.created_at
    };

    // Update cache and publish — pass shop_id for targeted cache invalidation
    await publishStockUpdate(newProduct.id, newProduct.stock_level, shopId);

    return res.status(201).json({ message: 'Product added successfully', data: mappedProduct });
  } catch (error) {
    return res.status(500).json({ error: error.message });
  }
};

// PATCH /stock - Update stock level
const updateStock = async (req, res) => {
  try {
    const { productId, stock_level } = req.body;

    if (!productId || stock_level === undefined) {
      return res.status(400).json({ error: 'productId and stock_level are required' });
    }

    // Demo mode: just update cache and publish
    if (process.env.SUPABASE_URL?.includes('placeholder')) {
      await publishStockUpdate(productId, stock_level);
      return res.status(200).json({ message: 'Stock updated successfully (demo)', data: { id: productId, stock_level } });
    }

    const { data, error } = await supabase
      .from('products')
      .update({ stock_level })
      .eq('id', productId)
      .select();

    if (error) throw error;
    
    if (data.length === 0) {
      return res.status(404).json({ error: 'Product not found' });
    }

    // Fetch shop_id for this product (for targeted cache invalidation)
    const shopId = data[0]?.shop_id || null;

    // Sync with cache and notify subscribers
    await publishStockUpdate(productId, stock_level, shopId);

    return res.status(200).json({ message: 'Stock updated successfully', data: data[0] });
  } catch (error) {
    return res.status(500).json({ error: error.message });
  }
};

// POST /receipts - Upload receipts
const uploadReceipt = async (req, res) => {
  try {
    // Uses Multer middleware in routes
    if (!req.file) {
      return res.status(400).json({ error: 'Receipt image/file is required' });
    }
    
    // In a real app, you might parse the image with OCR here.
    // For now, we store metadata in Supabase.
    const metadata = {
      originalName: req.file.originalname,
      mimetype: req.file.mimetype,
      size: req.file.size,
      uploadDate: new Date().toISOString()
    };

    const { data, error } = await supabase
      .from('receipts')
      .insert([metadata])
      .select();

    // Note: error handles if table doesn't exist yet, but assuming it does.
    if (error) throw error;

    return res.status(201).json({ 
      message: 'Receipt uploaded and parsed successfully',
      data: data ? data[0] : metadata
    });
  } catch (error) {
    return res.status(500).json({ error: error.message });
  }
};

// PUT /products/:id - Update product details (shop_owner only)
const updateProduct = async (req, res) => {
  try {
    const { id } = req.params;
    const { name, description, price } = req.body;

    const { data, error } = await supabase
      .from('products')
      .update({ name, description, price })
      .eq('id', id)
      .select();

    if (error) throw error;
    
    if (data.length === 0) {
      return res.status(404).json({ error: 'Product not found' });
    }

    // Invalidate per-shop and legacy caches
    const shopId = data[0]?.shop_id || null;
    await redisClient.del('all_products');
    await redisClient.del('products:all');
    if (shopId) await redisClient.del(`products:shop:${shopId}`);

    return res.status(200).json({ message: 'Product updated successfully', data: data[0] });
  } catch (error) {
    return res.status(500).json({ error: error.message });
  }
};

// DELETE /products/:id - Delete product (shop_owner only)
const deleteProduct = async (req, res) => {
  try {
    const { id } = req.params;

    const { data, error } = await supabase
      .from('products')
      .delete()
      .eq('id', id)
      .select();

    if (error) throw error;
    
    if (data.length === 0) {
      return res.status(404).json({ error: 'Product not found' });
    }

    // Invalidate per-shop and legacy caches
    const shopId = data[0]?.shop_id || null;
    await redisClient.del('all_products');
    await redisClient.del('products:all');
    if (shopId) await redisClient.del(`products:shop:${shopId}`);
    await redisClient.del(`product:${id}:stock`);

    return res.status(200).json({ message: 'Product deleted successfully' });
  } catch (error) {
    return res.status(500).json({ error: error.message });
  }
};

module.exports = {
  publishStockUpdate,
  getProducts,
  addProduct,
  updateProduct,
  deleteProduct,
  updateStock,
  uploadReceipt
};
