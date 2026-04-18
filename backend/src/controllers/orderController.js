const { supabase, createScopedClient } = require('../supabaseClient');
const redisClient = require('../redisClient');
const { publishStockUpdate } = require('./inventoryController');

// Helper to publish order events for WebSocket notifications
const publishOrderEvent = async (userId, orderId, status) => {
  await redisClient.publish('order_events', JSON.stringify({
    userId,
    orderId,
    status,
    timestamp: new Date().toISOString()
  }));
};

// POST /order
const createOrder = async (req, res) => {
  try {
    const { productId, quantity, items, shop_id, delivery_notes } = req.body;
    const userId = req.user.sub;

    // Check if using placeholder URL to avoid crashing for demo
    if (process.env.SUPABASE_URL?.includes('placeholder')) {
      const mockOrder = {
        id: `demo-order-${Date.now()}`,
        user_id: userId,
        status: 'CONFIRMED',
        total_price: 150,
        created_at: new Date().toISOString()
      };
      await publishOrderEvent(userId, mockOrder.id, 'CONFIRMED');
      return res.status(201).json({ message: 'Demo Order placed successfully', order: mockOrder });
    }

    // Normalize input: handle both single item and items array
    let orderItems = items;
    if (!orderItems && productId && quantity) {
      orderItems = [{ product_id: productId, quantity }];
    }

    if (!orderItems || !Array.from(orderItems).length) {
      return res.status(400).json({ error: 'At least one item is required' });
    }

    let totalOrderPrice = 0;
    const processedItems = [];
    let targetShopId = shop_id;

    // Use a scoped client to respect RLS
    const userSupabase = createScopedClient(req.token);

    // 1. Validate all products and stock
    let isRedisOrder = false;

    for (const item of orderItems) {
      let productData = null;

      // Check Redis first for fallback products
      const redisProductRaw = await redisClient.get(`product:${item.product_id}`);
      if (redisProductRaw) {
        productData = JSON.parse(redisProductRaw);
        isRedisOrder = true;
      } else {
        const { data: pData, error: productError } = await userSupabase
          .from('products')
          .select('*')
          .eq('id', item.product_id)
          .single();
        if (!productError && pData) productData = pData;
      }

      if (!productData) {
        return res.status(404).json({ error: `Product ${item.product_id} not found` });
      }

      if (productData.stock_level < item.quantity) {
        return res.status(400).json({ error: `Insufficient stock for ${productData.name}` });
      }

      if (!targetShopId) targetShopId = productData.shop_id;
      
      const itemTotal = parseFloat(productData.price) * item.quantity;
      totalOrderPrice += itemTotal;
      
      processedItems.push({
        ...item,
        price_at_purchase: productData.price,
        new_stock: productData.stock_level - item.quantity,
        product_name: productData.name
      });
    }

    if (!targetShopId) {
      return res.status(400).json({ error: 'Shop ID could not be determined' });
    }

    // Fallback users (who hit rate limit) aren't in Supabase auth.users, so FK constraints fail.
    // Force Redis storage if it's a Redis product or a Redis fallback user
    const redisUserRaw = await redisClient.get(`user_role:${req.user.email?.toLowerCase().trim()}`);
    if (redisUserRaw) isRedisOrder = true;

    if (isRedisOrder) {
      const orderId = require('node:crypto').randomUUID();
      const orderData = {
        id: orderId,
        user_id: userId,
        shop_id: targetShopId,
        total_price: totalOrderPrice,
        status: 'CONFIRMED',
        delivery_notes: delivery_notes || '',
        created_at: new Date().toISOString(),
        items: processedItems.map(i => ({
           product_id: i.product_id,
           product: { name: i.product_name },
           quantity: i.quantity,
           price_at_purchase: i.price_at_purchase
        }))
      };

      await redisClient.setEx(`order:${orderId}`, 3600 * 24 * 30, JSON.stringify(orderData));
      
      const userOrdersRaw = await redisClient.get(`orders:user:${userId}`);
      const userOrders = userOrdersRaw ? JSON.parse(userOrdersRaw) : [];
      userOrders.unshift(orderData);
      await redisClient.setEx(`orders:user:${userId}`, 3600 * 24 * 30, JSON.stringify(userOrders));

      for (const item of processedItems) {
         const pRaw = await redisClient.get(`product:${item.product_id}`);
         if (pRaw) {
             const p = JSON.parse(pRaw);
             p.stock_level = item.new_stock;
             await redisClient.setEx(`product:${item.product_id}`, 3600 * 24 * 30, JSON.stringify(p));
             
             const pListRaw = await redisClient.get(`products:shop:${targetShopId}`);
             if (pListRaw) {
                const pList = JSON.parse(pListRaw);
                const idx = pList.findIndex(x => x.id === item.product_id);
                if (idx !== -1) {
                   pList[idx].stock_level = item.new_stock;
                   await redisClient.setEx(`products:shop:${targetShopId}`, 3600 * 24 * 30, JSON.stringify(pList));
                }
             }
         }
         await publishStockUpdate(item.product_id, item.new_stock, targetShopId);
      }

      await publishOrderEvent(userId, orderId, 'CONFIRMED');
      console.log('Successfully created Redis fallback order:', orderId);
      return res.status(201).json({ message: 'Order placed successfully', order: orderData });
    }

    // 2. Create the order in Supabase
    const { data: orderData, error: orderError } = await userSupabase
      .from('orders')
      .insert([{
        user_id: userId,
        shop_id: targetShopId,
        total_price: totalOrderPrice,
        status: 'CONFIRMED'
      }])
      .select();

    if (orderError) throw orderError;
    const order = orderData[0];
    console.log('Successfully created order in Supabase:', order);

    // 3. Create order items and update stock
    for (const item of processedItems) {
      await userSupabase.from('order_items').insert([{
        order_id: order.id,
        product_id: item.product_id,
        quantity: item.quantity,
        price_at_purchase: item.price_at_purchase
      }]);

      await userSupabase.from('products')
        .update({ stock_level: item.new_stock })
        .eq('id', item.product_id);

      await publishStockUpdate(item.product_id, item.new_stock, targetShopId);
    }

    await publishOrderEvent(userId, order.id, 'CONFIRMED');

    return res.status(201).json({ 
      message: 'Order placed successfully', 
      order: { ...order, id: order.id } 
    });
  } catch (error) {
    console.error('Create Order Error:', error);
    return res.status(500).json({ error: error.message });
  }
};

// GET /order/:id
const getOrderById = async (req, res) => {
  try {
    const { id } = req.params;
    const userId = req.user.sub;
    const role = req.user.user_metadata?.role;

    // Check if using placeholder URL to avoid crashing for demo
    if (process.env.SUPABASE_URL?.includes('placeholder')) {
      const mockOrder = {
        id: id,
        user_id: userId,
        shop_id: "shop-1",
        shop_name: "Demo Shop",
        items: [
          {
            product_id: "prod-1",
            product_name: "Fresh Apples",
            quantity: 1,
            unit_price: 2.99,
            unit: "kg"
          }
        ],
        total: 2.99,
        status: 'CONFIRMED',
        created_at: new Date().toISOString()
      };
      return res.status(200).json({ data: mockOrder });
    }

    // Check Redis fallback orders first
    const redisOrderRaw = await redisClient.get(`order:${id}`);
    if (redisOrderRaw) {
      const orderData = JSON.parse(redisOrderRaw);
      if (orderData.user_id !== userId) {
        return res.status(403).json({ error: 'Access denied' });
      }
      
      const shopRaw = await redisClient.get(`shop:id:${orderData.shop_id}`);
      const shopName = shopRaw ? JSON.parse(shopRaw).name : 'Local Shop';
      
      const formattedOrder = {
        id: orderData.id,
        shop_id: orderData.shop_id,
        shop_name: shopName,
        status: orderData.status,
        total: parseFloat(orderData.total_price),
        created_at: orderData.created_at,
        delivery_notes: orderData.delivery_notes,
        items: (orderData.items || []).map(item => ({
          product_id: item.product_id,
          product_name: item.product?.name || 'Product',
          quantity: item.quantity,
          unit_price: parseFloat(item.price_at_purchase),
          unit: 'pcs'
        }))
      };
      return res.status(200).json({ data: formattedOrder });
    }

    const userSupabase = createScopedClient(req.token);
    console.log(`[GET_ORDER] Fetching order ${id} for user ${userId} (role: ${role})`);

    // Try complex query first — note: `unit` is not a real DB column, so omit it
    let { data, error } = await userSupabase
      .from('orders')
      .select(`
        *,
        shop:shops(name),
        items:order_items(
          *,
          product:products(name)
        )
      `)
      .eq('id', id)
      .eq('user_id', userId)
      .single();

    if (error) {
      console.warn(`[GET_ORDER] Complex query failed for order ${id}:`, error.message);
      
      // Fallback: Try simple query to check if order exists but joins failed
      const { data: simpleData, error: simpleError } = await userSupabase
        .from('orders')
        .select('*')
        .eq('id', id)
        .eq('user_id', userId)
        .single();
        
      if (simpleError) {
        console.error(`[GET_ORDER] Simple query also failed for order ${id}:`, simpleError.message);
        return res.status(404).json({ error: 'Order not found or access denied' });
      }
      
      console.log(`[GET_ORDER] Order ${id} found with simple query, joins are likely the issue.`);
      data = simpleData;
    }

    if (!data) {
      return res.status(404).json({ error: 'Order not found' });
    }

    // Transform data to match frontend model
    const formattedOrder = {
      id: data.id,
      shop_id: data.shop_id,
      shop_name: data.shop?.name || 'Local Shop',
      status: data.status,
      total: parseFloat(data.total_price),
      created_at: data.created_at,
      delivery_notes: data.delivery_notes,
      items: (data.items || []).map(item => ({
        product_id: item.product_id,
        product_name: item.product?.name || 'Product',
        quantity: item.quantity,
        unit_price: parseFloat(item.price_at_purchase),
        unit: 'pcs'   // `unit` is not stored in DB; default to 'pcs'
      }))
    };

    return res.status(200).json({ data: formattedOrder });
  } catch (error) {
    return res.status(500).json({ error: error.message });
  }
};

// GET /orders
const getUserOrders = async (req, res) => {
  try {
    const userId = req.user.sub;
    let allOrders = [];

    // Fetch from Redis fallback orders
    const redisOrdersRaw = await redisClient.get(`orders:user:${userId}`);
    if (redisOrdersRaw) {
      allOrders = JSON.parse(redisOrdersRaw);
    }

    // Fetch from Supabase
    const userSupabase = createScopedClient(req.token);
    const { data: supabaseOrders, error } = await userSupabase
      .from('orders')
      .select('*')
      .eq('user_id', userId)
      .order('created_at', { ascending: false });

    if (!error && supabaseOrders) {
      allOrders = [...allOrders, ...supabaseOrders];
      // Sort merged list by created_at descending
      allOrders.sort((a, b) => new Date(b.created_at) - new Date(a.created_at));
    }

    return res.status(200).json({ data: allOrders });
  } catch (error) {
    return res.status(500).json({ error: error.message });
  }
};

module.exports = {
  createOrder,
  getOrderById,
  getUserOrders,
  publishOrderEvent
};
