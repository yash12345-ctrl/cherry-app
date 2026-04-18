const WebSocket = require('ws');
const jwt = require('jsonwebtoken');
const { createClient } = require('redis');
const { sendPushNotification } = require('./firebaseClient');
const { supabase } = require('./supabaseClient');

const setupWebSocket = (server) => {
  // Mount WS on /api/notification/ws
  const wss = new WebSocket.Server({ server, path: '/api/notification/ws' });
  
  const subscriber = createClient({
    url: process.env.REDIS_URL || 'redis://localhost:6379'
  });

  subscriber.on('error', (err) => console.error('Redis Subscriber Error', err));

  (async () => {
    try {
      await subscriber.connect();
      console.log('Redis subscriber connected for WebSockets & FCM Push Notifications');

      // Helper to fetch user's FCM token from Supabase
      const getUserFcmToken = async (userId) => {
        // Assume users table or users_metadata table stores fcm_token
        const { data, error } = await supabase
          .from('profiles') // Assuming profiles table has it, fallback gracefully
          .select('fcm_token')
          .eq('id', userId)
          .single();
        if (error || !data) return null;
        return data.fcm_token;
      };

      // 1. Listen to Order Events
      await subscriber.subscribe('order_events', async (message) => {
        const event = JSON.parse(message);
        
        // Broadcast via WS
        wss.clients.forEach((client) => {
          if (client.readyState === WebSocket.OPEN && client.userId === event.userId) {
            client.send(JSON.stringify({ type: 'ORDER_UPDATE', data: event }));
          }
        });

        // FCM Push Notification
        const fcmToken = await getUserFcmToken(event.userId);
        if (fcmToken) {
          await sendPushNotification(
            fcmToken,
            'Order Update',
            `Your order #${event.orderId} is now ${event.status}`,
            { orderId: event.orderId }
          );
        }
      });

      // 2. Listen to Stock Alerts
      await subscriber.subscribe('stock_updates', async (message) => {
        const event = JSON.parse(message);
        
        // Broadcast stock update via WS to shop_owners
        wss.clients.forEach((client) => {
          if (client.readyState === WebSocket.OPEN && client.role === 'shop_owner') {
            client.send(JSON.stringify({ type: 'STOCK_ALERT', data: event }));
          }
        });

        // FCM for low stock (e.g. stock <= 5)
        if (event.newStock <= 5) {
          // If we had all shop_owners FCM tokens, we'd loop and send them here.
          console.log(`LOW STOCK ALERT: Product ${event.productId} dropped to ${event.newStock}`);
        }
      });

      // 3. Listen to Manual Notifications (POST /notify)
      await subscriber.subscribe('manual_notifications', (message) => {
        const event = JSON.parse(message);
        wss.clients.forEach((client) => {
          if (client.readyState === WebSocket.OPEN && client.userId === event.userId) {
            client.send(JSON.stringify({ type: 'MANUAL_NOTIFICATION', data: event }));
          }
        });
      });

    } catch (error) {
      console.error('Failed to setup Redis subscriber', error);
    }
  })();

  wss.on('connection', (ws, req) => {
    // ws://localhost:8000/api/notification/ws?token=xxx
    const url = new URL(req.url, `http://${req.headers.host}`);
    const token = url.searchParams.get('token');

    if (!token) {
      ws.close(1008, 'Token required');
      return;
    }

    try {
      const decoded = jwt.verify(token, process.env.SUPABASE_JWT_SECRET);
      ws.userId = decoded.sub;
      ws.role = decoded.user_metadata?.role; // Save role to target broadcasts
      
      ws.send(JSON.stringify({ type: 'CONNECTED', message: 'Connected to notification stream' }));
    } catch (err) {
      console.error('WebSocket Authentication Error:', err.message);
      ws.close(1008, 'Invalid token');
      return;
    }
  });

  return wss;
};

module.exports = setupWebSocket;
