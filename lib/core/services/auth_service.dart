import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart' as app;
import '../theme/app_colors.dart';

class AuthService {
  AuthService(this._dio);
  final Dio _dio;

  Future<app.User?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');
    if (token == null) return null;
    
    try {
      final response = await _dio.get('/auth/me');
      final data = response.data;
      return app.User(
        id: data['id'],
        email: data['email'],
        name: data['name'] ?? 'User',
        role: data['role'] == 'shop_owner' ? UserRole.owner : UserRole.shopper,
        shopId: 'shop-1',
      );
    } catch (e) {
      await prefs.remove('jwt_token');
      return null;
    }
  }

  Future<String?> getJwt() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('jwt_token');
  }

  Future<app.User> signInWithEmail(String email, String password) async {
    try {
      final response = await _dio.post('/auth/login', data: {
        'email': email,
        'password': password,
      });
      
      final session = response.data['session'];
      if (session == null) {
        throw Exception('Login succeeded but no session was returned. Please check your email to confirm your account.');
      }
      final token = session['access_token'] as String;
      final userMeta = response.data['user']['user_metadata'] as Map<String, dynamic>? ?? {};
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('jwt_token', token);
      
      return app.User(
        id: response.data['user']['id'],
        email: email,
        name: userMeta['name'] ?? 'User',
        role: userMeta['role'] == 'shop_owner' ? UserRole.owner : UserRole.shopper,
        shopId: 'shop-1',
      );
    } on DioException catch (e) {
      throw Exception(e.response?.data['error'] ?? e.message);
    }
  }

  Future<app.User> signUp({
    required String email,
    required String password,
    required String name,
    String? shopName,
    String role = 'shop_owner',
  }) async {
    try {
      final response = await _dio.post('/auth/register', data: {
        'email': email,
        'password': password,
        'name': name,
        'role': role,
        if (shopName != null && shopName.isNotEmpty) 'shopName': shopName,
      });
      
      final session = response.data['session'];
      if (session == null) {
        throw Exception('Registration succeeded but email confirmation is required. Please check your inbox.');
      }
      final token = session['access_token'] as String;
      final userMeta = response.data['user']['user_metadata'] as Map<String, dynamic>? ?? {};
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('jwt_token', token);
      
      return app.User(
        id: response.data['user']['id'],
        email: email,
        name: userMeta['name'] ?? 'User',
        role: role == 'shop_owner' ? UserRole.owner : UserRole.shopper,
        shopId: role == 'shop_owner' ? 'shop-1' : null,
      );
    } on DioException catch (e) {
      throw Exception(e.response?.data['error'] ?? e.message);
    }
  }

  Future<app.User> continueAsGuest({
    required String name,
    required String phone,
  }) async {
    // Generate dummy shopper
    return app.User(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      email: 'guest@example.com',
      name: name,
      role: UserRole.shopper,
    );
  }

  Future<void> signOut() async {
    try {
      await _dio.post('/auth/logout');
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
  }
}
