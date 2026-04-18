import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../constants/route_names.dart';
import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../../features/onboarding/splash_page.dart';
import '../../features/onboarding/onboarding_page.dart';
import '../../features/shared/role_select_page.dart';
import '../../features/auth/login_page.dart';
import '../../features/auth/register_page.dart';
import '../../features/auth/shopper_login_page.dart';
import '../../features/auth/shopper_register_page.dart';
import '../../features/setup/product_setup_page.dart';
import '../../features/receipt/upload_receipt_page.dart';
import '../../features/dashboard/inventory_dashboard_page.dart';
import '../../features/discovery/store_discovery_page.dart';
import '../../features/browse/product_browse_page.dart';
import '../../features/order/place_order_page.dart';
import '../../features/order/order_status_page.dart';
import '../../features/shared/settings_page.dart';
import '../../features/shared/notifications_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);
  
  return GoRouter(
    initialLocation: RouteNames.splash,
    redirect: (context, state) {
      final isAuthenticated = authState.value != null;
      final isAuthRoute = state.matchedLocation == RouteNames.login || 
                         state.matchedLocation == RouteNames.register ||
                         state.matchedLocation == RouteNames.shopperLogin ||
                         state.matchedLocation == RouteNames.shopperRegister ||
                         state.matchedLocation == RouteNames.splash ||
                         state.matchedLocation == RouteNames.onboarding ||
                         state.matchedLocation == RouteNames.roleSelect;
      final isSharedRoute = state.matchedLocation == RouteNames.settings ||
          state.matchedLocation == RouteNames.notifications;
      
      final userRole = authState.value?.role;
      
      // Not authenticated and trying to access protected route
      if (!isAuthenticated && !isAuthRoute && !isSharedRoute) {
        return RouteNames.login;
      }
      
      // Authenticated but on auth routes
      if (isAuthenticated && isAuthRoute) {
        if (userRole == UserRole.owner) {
          return RouteNames.dashboard;
        } else if (userRole == UserRole.shopper) {
          return RouteNames.discover;
        }
      }
      
      // Role-based access control
      if (isAuthenticated) {
        final isOwnerRoute = state.matchedLocation == RouteNames.dashboard ||
                            state.matchedLocation == RouteNames.setup ||
                            state.matchedLocation == RouteNames.uploadReceipt;
        final isShopperRoute = state.matchedLocation == RouteNames.discover ||
                               state.matchedLocation.startsWith('/browse') ||
                               state.matchedLocation.startsWith('/order');
        
        if (userRole == UserRole.owner && isShopperRoute) {
          return RouteNames.dashboard;
        }
        if (userRole == UserRole.shopper && isOwnerRoute) {
          return RouteNames.discover;
        }
      }
      
      return null;
    },
    routes: [
      GoRoute(
        path: RouteNames.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: RouteNames.onboarding,
        builder: (context, state) => const OnboardingPage(),
      ),
      GoRoute(
        path: RouteNames.roleSelect,
        builder: (context, state) => const RoleSelectPage(),
      ),
      GoRoute(
        path: RouteNames.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: RouteNames.register,
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: RouteNames.shopperLogin,
        builder: (context, state) => const ShopperLoginPage(),
      ),
      GoRoute(
        path: RouteNames.shopperRegister,
        builder: (context, state) => const ShopperRegisterPage(),
      ),
      GoRoute(
        path: RouteNames.setup,
        builder: (context, state) => const ProductSetupPage(),
      ),
      GoRoute(
        path: RouteNames.uploadReceipt,
        builder: (context, state) => const UploadReceiptPage(),
      ),
      GoRoute(
        path: RouteNames.dashboard,
        builder: (context, state) => const InventoryDashboardPage(),
      ),
      GoRoute(
        path: RouteNames.discover,
        builder: (context, state) => const StoreDiscoveryPage(),
      ),
      GoRoute(
        path: '${RouteNames.browse}/:shopId',
        builder: (context, state) {
          final shopId = state.pathParameters['shopId']!;
          return ProductBrowsePage(shopId: shopId);
        },
      ),
      GoRoute(
        path: '${RouteNames.order}/:shopId',
        builder: (context, state) {
          final shopId = state.pathParameters['shopId']!;
          return PlaceOrderPage(shopId: shopId);
        },
      ),
      GoRoute(
        path: '${RouteNames.orderStatus}/:orderId',
        builder: (context, state) {
          final orderId = state.pathParameters['orderId']!;
          return OrderStatusPage(orderId: orderId);
        },
      ),
      GoRoute(
        path: RouteNames.settings,
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: RouteNames.notifications,
        builder: (context, state) => const NotificationsPage(),
      ),
    ],
  );
});
