const { supabase } = require('./supabaseClient');
const redisClient = require('./redisClient');

const setupRealtimeSync = () => {
  supabase
    .channel('products-db-changes')
    .on(
      'postgres_changes',
      { event: '*', schema: 'public', table: 'products' },
      async (payload) => {
        console.log(`Supabase Realtime Sync: ${payload.eventType} on Product ${payload.new?.id || payload.old?.id}`);
        
        // 1. Invalidate full products list cache
        await redisClient.del('all_products');

        // 2. If it's an update, aggressively update the specific product's stock cache
        if (payload.eventType === 'UPDATE' && payload.new) {
          const productId = payload.new.id;
          const newStock = payload.new.stock_level;
          await redisClient.set(`product:${productId}:stock`, newStock);
          
          // Optionally push this into our own Redis Pub/Sub in case other microservices need to know
          await redisClient.publish('stock_updates', JSON.stringify({
            productId,
            newStock,
            timestamp: new Date().toISOString()
          }));
        }
      }
    )
    .subscribe((status) => {
      if (status === 'SUBSCRIBED') {
        console.log('Successfully subscribed to Supabase Realtime for public.products');
      }
    });
};

module.exports = setupRealtimeSync;
