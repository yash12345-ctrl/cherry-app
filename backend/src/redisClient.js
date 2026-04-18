const { createClient } = require('redis');

const redisClient = createClient({
  url: process.env.REDIS_URL || 'redis://localhost:6379'
});

redisClient.on('error', (err) => console.error('Redis Client Error', err));

// Connect automatically
(async () => {
  try {
    await redisClient.connect();
    console.log('Connected to Redis / Valkey');
  } catch (error) {
    console.error('Failed to connect to Redis / Valkey', error);
  }
})();

module.exports = redisClient;
