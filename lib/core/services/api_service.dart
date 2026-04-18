import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppException implements Exception {
  final String message;
  final int? code;

  AppException(this.message, {this.code});

  @override
  String toString() => message;
}

class ApiResponse {
  final dynamic data;
  const ApiResponse(this.data);
}

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(BaseOptions(
    baseUrl: 'http://192.168.1.5:8000/api', // Maps to monolith backend
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  ));

  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) async {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
      return handler.next(options);
    },
  ));

  return dio;
});

final apiServiceProvider = Provider<ApiService>((ref) {
  return ApiService(ref.watch(dioProvider));
});

class ApiService {
  ApiService(this._dio);
  final Dio _dio;

  Future<ApiResponse> get(
    String path, {
    Map<String, dynamic>? queryParams,
  }) async {
    try {
      // Map frontend mock paths to backend routes
      if (path.startsWith('/shops/') && path.endsWith('/products')) {
        final shopId = path.split('/')[2];
        final response = await _dio.get('/shops/$shopId/products');
        return ApiResponse(response.data);
      }
      if (path == '/inventory' || path == '/inventory/products' || path.endsWith('/products') && !path.startsWith('/shops/')) {
        final response = await _dio.get('/inventory/products');
        return ApiResponse(response.data);
      }
      if (path == '/shops') {
        final response = await _dio.get('/shops', queryParameters: queryParams);
        return ApiResponse(response.data);
      }
      if (path.startsWith('/orders/')) {
        final orderId = path.split('/')[2];
        final response = await _dio.get('/order/$orderId');
        return ApiResponse(response.data['data'] ?? response.data);
      }
      
      final response = await _dio.get(path, queryParameters: queryParams);
      return ApiResponse(response.data);
    } on DioException catch (e) {
      final errorMessage = e.response?.data is Map ? e.response?.data['error'] : null;
      throw AppException(errorMessage ?? e.message ?? 'Unknown error', code: e.response?.statusCode);
    }
  }

  Future<ApiResponse> post(String path, {dynamic data}) async {
    try {
      // Map paths
      if (path == '/products') {
        final response = await _dio.post('/inventory/products', data: data);
        return ApiResponse(response.data);
      }
      if (path.endsWith('/quantity')) {
        final payload = data as Map<String, dynamic>;
        final response = await _dio.patch('/inventory/stock', data: {
          'productId': path.split('/')[2],
          'stock_level': payload['quantity'],
        });
        return ApiResponse(response.data);
      }
      if (path == '/orders') {
        final payload = data as Map<String, dynamic>;
        // Send the entire payload to the backend
        final response = await _dio.post('/order', data: payload);
        
        final responseData = response.data as Map<String, dynamic>;
        final orderData = responseData['order'] ?? responseData['data'];
        
        String orderId = 'dummy_id';
        if (orderData != null && orderData is Map) {
          orderId = orderData['id']?.toString() ?? 'dummy_id';
        }
        
        return ApiResponse({'order_id': orderId});
      }
      
      final response = await _dio.post(path, data: data);
      return ApiResponse(response.data);
    } on DioException catch (e) {
      final errorMessage = e.response?.data is Map ? e.response?.data['error'] : null;
      throw AppException(errorMessage ?? e.message ?? 'Unknown error', code: e.response?.statusCode);
    }
  }

  Future<ApiResponse> processReceipt(File? file) async {
    return const ApiResponse({'ok': true});
  }
}
