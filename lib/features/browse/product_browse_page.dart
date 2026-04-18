import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/route_names.dart';
import '../../core/models/product.dart';
import '../../core/providers/order_provider.dart';
import '../../core/providers/shop_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/error_state.dart';
import '../../widgets/shimmer_card.dart';

class ProductBrowsePage extends ConsumerWidget {
  const ProductBrowsePage({super.key, required this.shopId});

  final String shopId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(shopProductsProvider(shopId));
    final orderState = ref.watch(orderProvider).value;
    final cartCount = orderState?.cartItems.fold<int>(0, (s, i) => s + i.quantity) ?? 0;
    final cartTotal = orderState?.cartTotal ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Browse Products'),
        actions: [
          if (cartCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Stack(
                alignment: Alignment.topRight,
                children: [
                  IconButton(
                    onPressed: () => context.push('${RouteNames.order}/$shopId'),
                    icon: const Icon(Icons.shopping_cart_outlined),
                  ),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AppColors.coral,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$cartCount',
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      body: productsAsync.when(
        loading: () => ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            ShimmerCard(height: 80),
            SizedBox(height: 8),
            ShimmerCard(height: 80),
            SizedBox(height: 8),
            ShimmerCard(height: 80),
          ],
        ),
        error: (error, _) => ErrorState(
          message: error.toString(),
          onRetry: () => ref.invalidate(shopProductsProvider(shopId)),
        ),
        data: (products) => ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index];
            return _ProductTile(product: product, shopId: shopId);
          },
        ),
      ),
      bottomNavigationBar: cartCount > 0
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                  onPressed: () => context.push('${RouteNames.order}/$shopId'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: AppColors.teal,
                  ),
                  child: Text(
                    'Review Order  •  \$${cartTotal.toStringAsFixed(0)}  ($cartCount items)',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

class _ProductTile extends ConsumerWidget {
  const _ProductTile({required this.product, required this.shopId});
  final Product product;
  final String shopId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderState = ref.watch(orderProvider).value;
    final cartItem = orderState?.cartItems.where((i) => i.productId == product.id).firstOrNull;
    final qty = cartItem?.quantity ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: qty > 0 ? AppColors.teal.withValues(alpha: 0.4) : AppColors.gray200,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            // Product info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text(
                    '${product.category} • ${product.quantity} ${product.unit}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.gray500),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Price
            Text(
              '\$${product.price.toStringAsFixed(0)}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 12),
            // Instant quantity controls
            if (qty == 0)
              _AddButton(onTap: () {
                HapticFeedback.lightImpact();
                ref.read(orderProvider.notifier).addToCart(product, 1);
              })
            else
              _QuantityControl(
                qty: qty,
                onDecrement: () {
                  HapticFeedback.lightImpact();
                  ref.read(orderProvider.notifier).updateQuantity(product.id, qty - 1);
                },
                onIncrement: () {
                  HapticFeedback.lightImpact();
                  ref.read(orderProvider.notifier).addToCart(product, 1);
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.teal,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Text(
          'Add',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
    );
  }
}

class _QuantityControl extends StatelessWidget {
  const _QuantityControl({required this.qty, required this.onDecrement, required this.onIncrement});
  final int qty;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.teal,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: onDecrement,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Icon(Icons.remove, color: Colors.white, size: 18),
            ),
          ),
          Text(
            '$qty',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
          ),
          GestureDetector(
            onTap: onIncrement,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Icon(Icons.add, color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}
