const express = require('express');
const router = express.Router();
const { verifyToken } = require('../middleware/authMiddleware');
const { createOrder, getOrderById, getUserOrders } = require('../controllers/orderController');

// All order endpoints require authentication
router.use(verifyToken);

// POST /order - Place an order
router.post('/', createOrder);

// GET /order/:id - Get specific order details
router.get('/:id', getOrderById);

// GET /orders - Get all orders for the current user
router.get('/', getUserOrders);

module.exports = router;
