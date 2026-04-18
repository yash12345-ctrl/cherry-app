import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/product.dart';
import '../models/shop.dart';
import '../services/api_service.dart';

final shopProvider = AsyncNotifierProvider<ShopNotifier, List<Shop>>(() => ShopNotifier());

class ShopNotifier extends AsyncNotifier<List<Shop>> {
  ApiService get _apiService => ref.read(apiServiceProvider);
  
  @override
  Future<List<Shop>> build() async {
    return await fetchShops();
  }
  
  Future<List<Shop>> fetchShops({String? search}) async {
    final response = await _apiService.get('/shops', queryParams: {
      if (search != null) 'search': search,
    });
    return (response.data as List).map((e) => Shop.fromJson(e)).toList();
  }
  
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = AsyncData(await fetchShops());
  }
}

final shopProductsProvider = FutureProvider.family<List<Product>, String>((ref, shopId) async {
  final apiService = ref.read(apiServiceProvider);
  final response = await apiService.get('/shops/$shopId/products');
  return (response.data as List)
      .map((entry) => Product.fromJson(Map<String, dynamic>.from(entry as Map)))
      .toList();
});
