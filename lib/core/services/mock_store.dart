import 'dart:math';

import '../models/order.dart';
import '../models/product.dart';
import '../models/shop.dart';
import '../models/user.dart';
import '../theme/app_colors.dart';

class MockReceiptRecord {
  final String filename;
  final String createdAt;
  final String status;

  const MockReceiptRecord({
    required this.filename,
    required this.createdAt,
    required this.status,
  });

  Map<String, dynamic> toJson() {
    return {
      'filename': filename,
      'created_at': createdAt,
      'status': status,
    };
  }
}

class MockStore {
  MockStore._();

  static final MockStore instance = MockStore._();

  final Random _random = Random();

  User? currentUser;
  bool setupComplete = false;

  final List<Product> inventoryProducts = [
    Product(
      id: 'p1',
      name: 'Premium Rice',
      category: 'Food',
      quantity: 28,
      unit: 'kg',
      price: 55,
      createdAt: DateTime.now().subtract(const Duration(days: 4)),
    ),
    Product(
      id: 'p2',
      name: 'Cooking Oil',
      category: 'General',
      quantity: 9,
      unit: 'litre',
      price: 140,
      createdAt: DateTime.now().subtract(const Duration(days: 3)),
    ),
    Product(
      id: 'p3',
      name: 'Soft Drink Pack',
      category: 'Beverages',
      quantity: 0,
      unit: 'pack',
      price: 95,
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
    ),
    Product(
      id: 'p4',
      name: 'Tea Leaves',
      category: 'Beverages',
      quantity: 14,
      unit: 'box',
      price: 80,
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
  ];

  final List<Shop> shops = [
    Shop(
      id: 'shop-1',
      name: 'Cherry Mart',
      ownerName: 'Yash',
      category: 'Groceries',
      address: 'MG Road',
      isOpen: true,
      productCount: 12,
      distance: 0.8,
    ),
    Shop(
      id: 'shop-2',
      name: 'Fresh Basket',
      ownerName: 'Aarav',
      category: 'Daily Essentials',
      address: 'Station Road',
      isOpen: true,
      productCount: 18,
      distance: 1.6,
    ),
    Shop(
      id: 'shop-3',
      name: 'Metro Needs',
      ownerName: 'Riya',
      category: 'Home Goods',
      address: 'Lake View',
      isOpen: false,
      productCount: 9,
      distance: 2.4,
    ),
  ];

  late final Map<String, List<Product>> shopCatalogs = {
    'shop-1': List<Product>.from(inventoryProducts),
    'shop-2': [
      Product(
        id: 's2-p1',
        name: 'Bread Loaf',
        category: 'Food',
        quantity: 21,
        unit: 'pcs',
        price: 35,
        createdAt: DateTime.now(),
      ),
      Product(
        id: 's2-p2',
        name: 'Milk',
        category: 'Beverages',
        quantity: 30,
        unit: 'pack',
        price: 28,
        createdAt: DateTime.now(),
      ),
      Product(
        id: 's2-p3',
        name: 'Egg Tray',
        category: 'Food',
        quantity: 11,
        unit: 'box',
        price: 72,
        createdAt: DateTime.now(),
      ),
    ],
    'shop-3': [
      Product(
        id: 's3-p1',
        name: 'Detergent',
        category: 'General',
        quantity: 7,
        unit: 'pack',
        price: 120,
        createdAt: DateTime.now(),
      ),
      Product(
        id: 's3-p2',
        name: 'Cleaning Spray',
        category: 'General',
        quantity: 5,
        unit: 'pcs',
        price: 160,
        createdAt: DateTime.now(),
      ),
    ],
  };

  final List<Order> orders = [];
  final List<MockReceiptRecord> receipts = [
    MockReceiptRecord(
      filename: 'vendor_receipt_apr17.jpg',
      createdAt: DateTime.now()
          .subtract(const Duration(days: 1))
          .toIso8601String(),
      status: 'processed',
    ),
  ];

  String nextId(String prefix) {
    return '$prefix-${DateTime.now().millisecondsSinceEpoch}-${_random.nextInt(9999)}';
  }

  User ownerFromEmail(String email) {
    return User(
      id: nextId('user'),
      email: email,
      name: 'Shop Owner',
      role: UserRole.owner,
      shopId: 'shop-1',
    );
  }

  User shopperFromGuest({
    required String name,
    required String phone,
  }) {
    return User(
      id: nextId('guest'),
      email: '$phone@guest.local',
      name: name,
      role: UserRole.shopper,
      phone: phone,
    );
  }
}
