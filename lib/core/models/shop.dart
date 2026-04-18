class Shop {
  final String id;
  final String name;
  final String ownerName;
  final String category;
  final String address;
  final bool isOpen;
  final int productCount;
  final double? distance;
  final String? imageUrl;

  Shop({
    required this.id,
    required this.name,
    required this.ownerName,
    required this.category,
    required this.address,
    required this.isOpen,
    required this.productCount,
    this.distance,
    this.imageUrl,
  });

  factory Shop.fromJson(Map<String, dynamic> json) {
    return Shop(
      id: json['id'],
      name: json['name'],
      ownerName: json['owner_name'],
      category: json['category'],
      address: json['address'],
      isOpen: json['is_open'] ?? false,
      productCount: json['product_count'] ?? 0,
      distance: json['distance']?.toDouble(),
      imageUrl: json['image_url'],
    );
  }
}