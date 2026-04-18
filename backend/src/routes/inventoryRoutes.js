const express = require('express');
const multer = require('multer');
const router = express.Router();
const { verifyToken, requireRole } = require('../middleware/authMiddleware');
const { getProducts, addProduct, updateProduct, deleteProduct, updateStock, uploadReceipt } = require('../controllers/inventoryController');

// Multer setup for receipt uploads (saving to memory)
const storage = multer.memoryStorage();
const upload = multer({ storage });

// Optional token middleware — attaches req.user if a valid token is present,
// but does NOT reject anonymous requests (used for shop-scoped product listing).
const optionalToken = (req, res, next) => {
  const authHeader = req.headers.authorization;
  if (authHeader && authHeader.startsWith('Bearer ')) {
    return verifyToken(req, res, next);
  }
  return next();
};

// GET /products - Anyone can view products; token is optional but enables owner-scoping
router.get('/products', optionalToken, getProducts);

// POST /products - Only shop owners can add new products
router.post('/products', verifyToken, requireRole(['shop_owner']), addProduct);

// PUT /products/:id - Only shop owners can update products
router.put('/products/:id', verifyToken, requireRole(['shop_owner']), updateProduct);

// DELETE /products/:id - Only shop owners can delete products
router.delete('/products/:id', verifyToken, requireRole(['shop_owner']), deleteProduct);

// PATCH /stock - Only shop owners can update stock levels
router.patch('/stock', verifyToken, requireRole(['shop_owner']), updateStock);

// POST /receipts - Only shop owners can upload receipts
router.post('/receipts', verifyToken, requireRole(['shop_owner']), upload.single('receipt'), uploadReceipt);

module.exports = router;
