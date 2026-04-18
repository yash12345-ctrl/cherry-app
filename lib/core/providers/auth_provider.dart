import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import 'inventory_provider.dart';
import 'shop_provider.dart';
import 'order_provider.dart';

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(ref.watch(dioProvider));
});

final authProvider = AsyncNotifierProvider<AuthNotifier, User?>(() => AuthNotifier());

class AuthNotifier extends AsyncNotifier<User?> {
  @override
  Future<User?> build() async {
    final authService = ref.read(authServiceProvider);
    return await authService.getCurrentUser();
  }
  
  Future<void> signIn(String email, String password) async {
    state = const AsyncLoading();
    try {
      final authService = ref.read(authServiceProvider);
      final user = await authService.signInWithEmail(email, password);
      state = AsyncData(user);
      // Invalidate all data providers so the new user gets fresh data
      _invalidateDataProviders();
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
  
  Future<void> signUp({
    required String email,
    required String password,
    required String name,
    String? shopName,
    String role = 'shop_owner',
  }) async {
    state = const AsyncLoading();
    try {
      final authService = ref.read(authServiceProvider);
      final user = await authService.signUp(
        email: email,
        password: password,
        name: name,
        shopName: shopName,
        role: role,
      );
      state = AsyncData(user);
      // Invalidate all data providers so the new user gets fresh data
      _invalidateDataProviders();
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
  
  Future<void> signOut() async {
    final authService = ref.read(authServiceProvider);
    await authService.signOut();
    // Clear all cached user-specific data before nulling the auth state
    _invalidateDataProviders();
    state = const AsyncData(null);
  }

  /// Invalidates all user-scoped data providers so the next user
  /// gets a fresh fetch instead of seeing the previous user's data.
  void _invalidateDataProviders() {
    ref.invalidate(inventoryProvider);
    ref.invalidate(shopProvider);
    ref.invalidate(orderProvider);
  }

  Future<void> continueAsGuest({
    required String name,
    required String phone,
  }) async {
    state = const AsyncLoading();
    try {
      final authService = ref.read(authServiceProvider);
      final user = await authService.continueAsGuest(name: name, phone: phone);
      state = AsyncData(user);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  UserRole get currentRole => state.value?.role ?? UserRole.none;
}
