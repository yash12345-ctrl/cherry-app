const { sendPushNotification } = require('../firebaseClient');
const redisClient = require('../redisClient');

// POST /notify - Manual notification sender (admin/shop_owner)
const sendManualNotification = async (req, res) => {
  try {
    const { token, userId, title, body, data } = req.body;

    if (!title || !body) {
      return res.status(400).json({ error: 'Title and body are required' });
    }

    // 1. Send via FCM Push Notification if token is provided
    if (token) {
      await sendPushNotification(token, title, body, data);
    }

    // 2. Publish to WebSocket via Redis if userId is provided
    if (userId) {
      await redisClient.publish('manual_notifications', JSON.stringify({
        userId,
        title,
        body,
        data,
        timestamp: new Date().toISOString()
      }));
    }

    return res.status(200).json({ message: 'Notification triggered successfully' });
  } catch (error) {
    return res.status(500).json({ error: error.message });
  }
};

module.exports = {
  sendManualNotification
};
