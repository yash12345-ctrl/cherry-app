enum OrderStatus { pending, confirmed, preparing, ready, completed, cancelled }

class OrderItem {
  final String productId;
  final String productName;
  final int quantity;
  final double unitPrice;
  final String unit;

  OrderItem({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.unit,
  });

  double get subtotal => quantity * unitPrice;

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      productId: json['product_id'],
      productName: json['product_name'],
      quantity: json['quantity'],
      unitPrice: json['unit_price'].toDouble(),
      unit: json['unit'],
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'product_id': productId,
      'product_name': productName,
      'quantity': quantity,
      'unit_price': unitPrice,
      'unit': unit,
    };
  }
}

class Order {
  final String id;
  final String shopId;
  final String shopName;
  final List<OrderItem> items;
  final OrderStatus status;
  final DateTime createdAt;
  final String? deliveryNotes;
  final double total;

  Order({
    required this.id,
    required this.shopId,
    required this.shopName,
    required this.items,
    required this.status,
    required this.createdAt,
    this.deliveryNotes,
    required this.total,
  });
  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'],
      shopId: json['shop_id'],
      shopName: json['shop_name'],
      items: (json['items'] as List)
          .map((e) => OrderItem.fromJson(e))
          .toList(),
      status: OrderStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => OrderStatus.pending,
      ),
      createdAt: DateTime.parse(json['created_at']),
      deliveryNotes: json['delivery_notes'],
      total: json['total'].toDouble(),
    );
  }

  Order copyWith({
    String? id,
    String? shopId,
    String? shopName,
    List<OrderItem>? items,
    OrderStatus? status,
    DateTime? createdAt,
    String? deliveryNotes,
    double? total,
  }) {
    return Order(
      id: id ?? this.id,
      shopId: shopId ?? this.shopId,
      shopName: shopName ?? this.shopName,
      items: items ?? this.items,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      deliveryNotes: deliveryNotes ?? this.deliveryNotes,
      total: total ?? this.total,
    );
  }
}