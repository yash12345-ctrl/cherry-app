import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/route_names.dart';
import '../../core/providers/order_provider.dart';

class PlaceOrderPage extends ConsumerStatefulWidget {
  const PlaceOrderPage({super.key, required this.shopId});

  final String shopId;

  @override
  ConsumerState<PlaceOrderPage> createState() => _PlaceOrderPageState();
}

class _PlaceOrderPageState extends ConsumerState<PlaceOrderPage> {
  final TextEditingController _notesController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final orderState = ref.watch(orderProvider).value ?? OrderState();

    return Scaffold(
      appBar: AppBar(title: const Text('Place Order')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ...orderState.cartItems.map(
            (item) => Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                title: Text(item.productName),
                subtitle: Text('${item.quantity} ${item.unit}'),
                trailing: Text('\$${item.subtotal.toStringAsFixed(0)}'),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notesController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Delivery notes',
              hintText: 'Optional instructions for the shop',
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Total: \$${orderState.cartTotal.toStringAsFixed(0)}',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: orderState.cartItems.isEmpty || _isSubmitting
                ? null
                : () async {
                    setState(() => _isSubmitting = true);
                    try {
                      final orderId = await ref.read(orderProvider.notifier).placeOrder(
                            widget.shopId,
                            deliveryNotes: _notesController.text.trim().isEmpty
                                ? null
                                : _notesController.text.trim(),
                          );
                      if (!context.mounted) {
                        return;
                      }
                      context.go('${RouteNames.orderStatus}/$orderId');
                    } catch (e) {
                      if (!context.mounted) return;
                      setState(() => _isSubmitting = false);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error: ${e.toString()}')),
                      );
                    }
                  },
            child: _isSubmitting
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text('Place Order'),
          ),
        ),
      ),
    );
  }
}
