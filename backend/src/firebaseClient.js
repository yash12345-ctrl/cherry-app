const admin = require('firebase-admin');

try {
  let credential;
  
  if (process.env.FIREBASE_SERVICE_ACCOUNT_KEY) {
    // Parse the JSON string from .env
    const serviceAccount = JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT_KEY);
    credential = admin.credential.cert(serviceAccount);
  } else {
    // Fallback: If GOOGLE_APPLICATION_CREDENTIALS is set in the environment, it uses that
    credential = admin.credential.applicationDefault();
  }

  admin.initializeApp({
    credential
  });
  console.log('Firebase Admin FCM initialized successfully');
} catch (error) {
  console.warn('Firebase Admin FCM initialization skipped/failed. Ensure FIREBASE_SERVICE_ACCOUNT_KEY is set in .env:', error.message);
}

const sendPushNotification = async (token, title, body, data = {}) => {
  if (!token) {
    console.warn('Push notification skipped: No FCM token provided');
    return;
  }
  
  try {
    const message = {
      notification: { title, body },
      data,
      token
    };
    const response = await admin.messaging().send(message);
    console.log('Successfully sent push notification via FCM:', response);
  } catch (error) {
    console.error('Error sending push notification via FCM:', error);
  }
};

module.exports = {
  admin,
  sendPushNotification
};
