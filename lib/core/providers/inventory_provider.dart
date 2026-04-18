import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/product.dart';
import '../services/api_service.dart';

final inventoryProvider = AsyncNotifierProvider<InventoryNotifier, List<Product>>(() => InventoryNotifier());

class InventoryNotifier extends AsyncNotifier<List<Product>> {
  ApiService get _apiService => ref.read(apiServiceProvider);
  
  @override
  Future<List<Product>> build() async {
    return await fetchInventory();
  }
  
  Future<List<Product>> fetchInventory() async {
    final response = await _apiService.get('/inventory');
    return (response.data as List)
        .map((e) => Product.fromJson(e))
        .toList();
  }
  
  Future<void> addProduct(Product product) async {
    state = const AsyncLoading();
    try {
      await _apiService.post('/products', data: product.toJson());
      state = AsyncData(await fetchInventory());
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
  
  Future<void> updateProductQuantity(String productId, int newQuantity) async {
    final currentProducts = state.value ?? [];
    final updatedProducts = currentProducts.map((p) {
      if (p.id == productId) return p.copyWith(quantity: newQuantity);
      return p;
    }).toList();
    
    state = AsyncData(updatedProducts);
    
    try {
      await _apiService.post('/products/$productId/quantity', data: {
        'quantity': newQuantity,
      });
    } catch (e) {
      state = AsyncData(currentProducts);
      rethrow;
    }
  }
  
  Future<void> completeSetup() async {
    await _apiService.post('/shops/complete-setup');
  }
}