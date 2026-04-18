import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/order_provider.dart';
import '../../widgets/error_state.dart';
import '../../widgets/shimmer_card.dart';

class OrderStatusPage extends ConsumerWidget {
  const OrderStatusPage({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(orderDetailsProvider(orderId));

    return Scaffold(
      appBar: AppBar(title: const Text('Order Status')),
      body: orderAsync.when(
        loading: () => ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            ShimmerCard(height: 120),
            SizedBox(height: 16),
            ShimmerCard(height: 220),
          ],
        ),
        error: (error, _) => ErrorState(
          message: error.toString(),
          onRetry: () => ref.invalidate(orderDetailsProvider(orderId)),
        ),
        data: (order) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                title: Text(order.shopName),
                subtitle: Text('Order ID: ${order.id}'),
                trailing: Chip(label: Text(order.status.name)),
              ),
            ),
            const SizedBox(height: 12),
            ...order.items.map(
              (item) => Card(
                child: ListTile(
                  title: Text(item.productName),
                  subtitle: Text('${item.quantity} ${item.unit}'),
                  trailing: Text('\$${item.subtotal.toStringAsFixed(0)}'),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Total: \$${order.total.toStringAsFixed(0)}',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ],
        ),
      ),
    );
  }
}
