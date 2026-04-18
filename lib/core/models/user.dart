import '../theme/app_colors.dart';
class User {
  final String id;
  final String email;
  final String name;
  final UserRole role;
  final String? shopId;
  final String? phone;

  User({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.shopId,
    this.phone,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      email: json['email'],
      name: json['name'],
      role: UserRole.values.firstWhere(
        (e) => e.name == json['role'],
        orElse: () => UserRole.none,
      ),
      shopId: json['shop_id'],
      phone: json['phone'],
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'role': role.name,
      'shop_id': shopId,
      'phone': phone,
    };
  }
}