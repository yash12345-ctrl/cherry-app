require('dotenv').config();
const express = require('express');
const cors = require('cors');
const morgan = require('morgan');

const { globalLimiter, authLimiter } = require('./middleware/rateLimiter');
const { errorHandler } = require('./middleware/errorHandler');

const authRoutes = require('./routes/authRoutes');
const inventoryRoutes = require('./routes/inventoryRoutes');
const orderRoutes = require('./routes/orderRoutes');
const notificationRoutes = require('./routes/notificationRoutes');
const shopRoutes = require('./routes/shopRoutes');

const { createServer } = require('node:http');
const setupWebSocket = require('./websocket');

const app = express();
const server = createServer(app);

// Global Middleware
app.use(cors());
app.use(morgan('combined'));
app.use(express.json()); // Parses JSON bodies for all routes
app.use(globalLimiter);

// Monolithic Routing
app.use('/api/auth', authLimiter, authRoutes);
app.use('/api/inventory', inventoryRoutes);
app.use('/api/shops', shopRoutes);
app.use('/api/order', orderRoutes);
app.use('/api/notification', notificationRoutes);

// Health check endpoint
app.get('/health', (req, res) => {
  res.status(200).json({ status: 'OK', message: 'Monolithic API is running' });
});

// Error handling middleware (must be registered after all routes)
app.use(errorHandler);

// Setup WebSocket Server
setupWebSocket(server);

// Setup Supabase Realtime to Redis Sync
const setupRealtimeSync = require('./realtimeSync');
setupRealtimeSync();

const PORT = process.env.PORT || 8000;
server.listen(PORT, () => {
  console.log(`Monolithic Server is running on port ${PORT}`);
});
