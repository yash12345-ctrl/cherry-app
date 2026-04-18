class Product {
  final String id;
  final String name;
  final String category;
  final int quantity;
  final String unit;
  final double price;
  final String? imageUrl;
  final int lowStockThreshold;
  final DateTime createdAt;

  Product({
    required this.id,
    required this.name,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.price,
    this.imageUrl,
    this.lowStockThreshold = 10,
    required this.createdAt,
  });

  bool get isLowStock => quantity > 0 && quantity <= lowStockThreshold;
  bool get isOutOfStock => quantity == 0;

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String,
      name: json['name'] as String,
      category: (json['category'] as String?) ?? 'General',
      // Accept both 'quantity' and 'stock_level' so Redis and Supabase responses both work
      quantity: (json['quantity'] ?? json['stock_level'] ?? 0) as int,
      unit: (json['unit'] as String?) ?? 'pcs',
      price: (json['price'] as num).toDouble(),
      imageUrl: json['image_url'] as String?,
      lowStockThreshold: (json['low_stock_threshold'] as int?) ?? 10,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'quantity': quantity,
      'unit': unit,
      'price': price,
      'image_url': imageUrl,
      'low_stock_threshold': lowStockThreshold,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Product copyWith({
    String? id,
    String? name,
    String? category,
    int? quantity,
    String? unit,
    double? price,
    String? imageUrl,
    int? lowStockThreshold,
    DateTime? createdAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      price: price ?? this.price,
      imageUrl: imageUrl ?? this.imageUrl,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}