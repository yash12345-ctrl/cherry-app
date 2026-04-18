const { supabase } = require('../supabaseClient');
const redisClient = require('../redisClient');

// GET /shops - Public: list all shops with product counts
const getShops = async (req, res) => {
  try {
    const { search } = req.query;
    const cacheKey = `all_shops:${search || ''}`;

    const cached = await redisClient.get(cacheKey);
    if (cached) {
      return res.status(200).json(JSON.parse(cached));
    }

    // 1. Fetch real shops from Supabase
    const { data: supabaseShops, error } = await supabase
      .from('shops')
      .select('id, name, description, owner_id, created_at');

    if (error) {
      console.warn('[getShops] Supabase query failed:', error.message);
    }
    const shops = supabaseShops || [];

    // 2. Fetch fallback shops stored in Redis (registered users who hit Supabase rate limits)
    const redisShopKeys = await redisClient.keys('shop:owner:*');
    for (const key of redisShopKeys) {
      const raw = await redisClient.get(key);
      if (raw) {
        const redisShop = JSON.parse(raw);
        // Avoid duplicates if somehow in Supabase too
        if (!shops.find(s => s.id === redisShop.id)) {
          shops.push(redisShop);
        }
      }
    }

    if (!shops || shops.length === 0) {
      return res.status(200).json([]);
    }

    // For each shop, count their products
    const shopIds = shops.filter(s => !s._source).map(s => s.id); // only Supabase shop IDs
    const { data: products } = shopIds.length > 0
      ? await supabase.from('products').select('id, shop_id').in('shop_id', shopIds)
      : { data: [] };

    // Count Redis products for fallback shops
    const productCountMap = {};
    (products || []).forEach(p => {
      productCountMap[p.shop_id] = (productCountMap[p.shop_id] || 0) + 1;
    });

    // Count Redis-stored products per fallback shop
    for (const shop of shops.filter(s => s._source === 'redis_fallback')) {
      const cachedProducts = await redisClient.get(`products:shop:${shop.id}`);
      productCountMap[shop.id] = cachedProducts ? JSON.parse(cachedProducts).length : 0;
    }

    // Fetch owner names from profiles (Supabase only)
    const ownerIds = shops.filter(s => !s._source).map(s => s.owner_id);
    const profileMap = {};
    if (ownerIds.length > 0) {
      const { data: profiles } = await supabase.from('profiles').select('id, name').in('id', ownerIds);
      (profiles || []).forEach(p => { profileMap[p.id] = p.name; });
    }

    const mapped = shops
      .filter(shop => {
        if (!search) return true;
        const q = search.toLowerCase();
        return shop.name.toLowerCase().includes(q) ||
               (shop.description || '').toLowerCase().includes(q);
      })
      .map(shop => ({
        id: shop.id,
        name: shop.name,
        owner_name: profileMap[shop.owner_id] || 'Shop Owner',
        category: 'General',
        address: '123 Market St',
        is_open: true,
        product_count: productCountMap[shop.id] || 0,
        distance: 1.2,
        image_url: null,
        description: shop.description || '',
      }));

    await redisClient.setEx(cacheKey, 300, JSON.stringify(mapped)); // cache 5 min
    return res.status(200).json(mapped);
  } catch (error) {
    console.error('[shopController.getShops]', error.message);
    return res.status(500).json({ error: error.message });
  }
};

// GET /shops/:shopId/products - Public: list all products for a shop
const getShopProducts = async (req, res) => {
  try {
    const { shopId } = req.params;

    // 1. Check if this is a Redis fallback shop
    const redisShopRaw = await redisClient.get(`shop:id:${shopId}`);
    if (redisShopRaw) {
      // This shop lives in Redis — serve its products from Redis too
      const redisProductsRaw = await redisClient.get(`products:shop:${shopId}`);
      const products = redisProductsRaw ? JSON.parse(redisProductsRaw) : [];

      // Normalize to the same shape Product.fromJson expects
      const mapped = products.map(p => ({
        id: p.id,
        name: p.name,
        category: p.category || 'General',
        quantity: p.quantity ?? p.stock_level ?? 0,
        unit: p.unit || 'pcs',
        price: parseFloat(p.price) || 0.0,
        image_url: p.image_url || null,
        low_stock_threshold: p.low_stock_threshold || 10,
        created_at: p.created_at,
        shop_id: p.shop_id,
      }));

      console.log(`[GET_SHOP_PRODUCTS] Redis shop ${shopId}: returning ${mapped.length} products`);
      return res.status(200).json(mapped);
    }

    // 2. Real Supabase shop — check short-lived cache first
    const cacheKey = `shop_products:${shopId}`;
    const cached = await redisClient.get(cacheKey);
    if (cached) {
      return res.status(200).json(JSON.parse(cached));
    }

    const { data, error } = await supabase
      .from('products')
      .select('*')
      .eq('shop_id', shopId);

    if (error) throw error;

    const mapped = (data || []).map(p => ({
      id: p.id,
      name: p.name,
      category: p.category || 'General',
      quantity: p.stock_level || 0,
      unit: p.unit || 'pcs',
      price: parseFloat(p.price) || 0.0,
      image_url: p.image_url || null,
      low_stock_threshold: p.low_stock_threshold || 10,
      created_at: p.created_at,
      shop_id: p.shop_id,
    }));

    await redisClient.setEx(cacheKey, 120, JSON.stringify(mapped)); // cache 2 min
    return res.status(200).json(mapped);
  } catch (error) {
    console.error('[shopController.getShopProducts]', error.message);
    return res.status(500).json({ error: error.message });
  }
};

module.exports = { getShops, getShopProducts };
