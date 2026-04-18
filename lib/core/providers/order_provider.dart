import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../services/api_service.dart';

final orderProvider = AsyncNotifierProvider<OrderNotifier, OrderState>(() => OrderNotifier());

class OrderState {
  final List<OrderItem> cartItems;
  final Order? currentOrder;
  
  OrderState({this.cartItems = const [], this.currentOrder});
  
  double get cartTotal => cartItems.fold(0, (sum, item) => sum + item.subtotal);
  
  OrderState copyWith({
    List<OrderItem>? cartItems,
    Order? currentOrder,
  }) {
    return OrderState(
      cartItems: cartItems ?? this.cartItems,
      currentOrder: currentOrder ?? this.currentOrder,
    );
  }
}

class OrderNotifier extends AsyncNotifier<OrderState> {
  ApiService get _apiService => ref.read(apiServiceProvider);
  
  @override
  Future<OrderState> build() async {
    return OrderState();
  }
  void addToCart(Product product, int quantity) {
    final currentState = state.value ?? OrderState();
    final existingIndex = currentState.cartItems.indexWhere(
      (item) => item.productId == product.id,
    );
    
    List<OrderItem> newItems = [...currentState.cartItems];
    
    if (existingIndex >= 0) {
      final existing = newItems[existingIndex];
      newItems[existingIndex] = OrderItem(
        productId: product.id,
        productName: product.name,
        quantity: existing.quantity + quantity,
        unitPrice: product.price,
        unit: product.unit,
      );
    } else {
      newItems.add(OrderItem(
        productId: product.id,
        productName: product.name,
        quantity: quantity,
        unitPrice: product.price,
        unit: product.unit,
      ));
    }
    
    state = AsyncData(currentState.copyWith(cartItems: newItems));
  }
  
  void removeFromCart(String productId) {
    final currentState = state.value ?? OrderState();
    final newItems = currentState.cartItems.where(
      (item) => item.productId != productId,
    ).toList();
    
    state = AsyncData(currentState.copyWith(cartItems: newItems));
  }
  
  void updateQuantity(String productId, int quantity) {
    if (quantity <= 0) {
      removeFromCart(productId);
      return;
    }
    
    final currentState = state.value ?? OrderState();
    final newItems = currentState.cartItems.map((item) {
      if (item.productId == productId) {
        return OrderItem(
          productId: item.productId,
          productName: item.productName,
          quantity: quantity,
          unitPrice: item.unitPrice,
          unit: item.unit,
        );
      }
      return item;
    }).toList();
    
    state = AsyncData(currentState.copyWith(cartItems: newItems));
  }
  
  void clearCart() {
    final currentState = state.value ?? OrderState();
    state = AsyncData(currentState.copyWith(cartItems: []));
  }
  
  Future<String> placeOrder(String shopId, {String? deliveryNotes}) async {
    final currentState = state.value ?? OrderState();
    
    final response = await _apiService.post('/orders', data: {
      'shop_id': shopId,
      'items': currentState.cartItems.map((e) => e.toJson()).toList(),
      'delivery_notes': deliveryNotes,
      'total': currentState.cartTotal,
    });
    
    clearCart();
    return response.data['order_id'];
  }
}

final orderDetailsProvider = FutureProvider.family<Order, String>((ref, orderId) async {
  final apiService = ref.read(apiServiceProvider);
  final response = await apiService.get('/orders/$orderId');
  return Order.fromJson(Map<String, dynamic>.from(response.data as Map));
});
