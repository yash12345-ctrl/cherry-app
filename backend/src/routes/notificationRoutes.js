const express = require('express');
const router = express.Router();
const { verifyToken, requireRole } = require('../middleware/authMiddleware');
const { sendManualNotification } = require('../controllers/notificationController');

// POST /api/notification/notify - Only shop owners can send manual push notifications
router.post('/notify', verifyToken, requireRole(['shop_owner']), sendManualNotification);

module.exports = router;
