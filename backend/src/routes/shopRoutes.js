const express = require('express');
const router = express.Router();
const { getShops, getShopProducts } = require('../controllers/shopController');

// GET /shops - Public: all shops
router.get('/', getShops);

// GET /shops/:shopId/products - Public: products for a specific shop
router.get('/:shopId/products', getShopProducts);

module.exports = router;
