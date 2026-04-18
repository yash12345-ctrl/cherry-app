import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/route_names.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/shop_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/shimmer_card.dart';

class StoreDiscoveryPage extends ConsumerStatefulWidget {
  const StoreDiscoveryPage({super.key});

  @override
  ConsumerState<StoreDiscoveryPage> createState() => _StoreDiscoveryPageState();
}

class _StoreDiscoveryPageState extends ConsumerState<StoreDiscoveryPage> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shopsAsync = ref.watch(shopProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Discover Stores'),
        actions: [
          IconButton(
            onPressed: () => context.push(RouteNames.notifications),
            icon: const Icon(Icons.notifications_outlined),
          ),
          IconButton(
            onPressed: () {
              ref.read(authProvider.notifier).signOut();
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: shopsAsync.when(
        loading: () => ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            ShimmerCard(height: 56),
            SizedBox(height: 16),
            ShimmerCard(height: 120),
            SizedBox(height: 12),
            ShimmerCard(height: 120),
          ],
        ),
        error: (error, _) => ErrorState(
          message: error.toString(),
          onRetry: () => ref.invalidate(shopProvider),
        ),
        data: (shops) {
          final filtered = shops.where((shop) {
            final query = _searchController.text.trim().toLowerCase();
            if (query.isEmpty) {
              return true;
            }
            return shop.name.toLowerCase().contains(query) ||
                shop.category.toLowerCase().contains(query);
          }).toList();

          return RefreshIndicator(
            onRefresh: () => ref.read(shopProvider.notifier).refresh(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Search stores',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 16),
                if (filtered.isEmpty)
                  const SizedBox(
                    height: 420,
                    child: EmptyState(message: 'No stores matched your search'),
                  )
                else
                  ...filtered.map(
                    (shop) => Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        leading: CircleAvatar(
                          backgroundColor: shop.isOpen
                              ? AppColors.coral.withValues(alpha: 0.15)
                              : AppColors.gray300,
                          child: Icon(
                            Icons.storefront,
                            color: shop.isOpen ? AppColors.coral : AppColors.gray600,
                          ),
                        ),
                        title: Text(shop.name),
                        subtitle: Text(
                          '${shop.category} • ${shop.address} • ${shop.distance?.toStringAsFixed(1) ?? '-'} km',
                        ),
                        trailing: FilledButton.tonal(
                          onPressed: () => context.push('${RouteNames.browse}/${shop.id}'),
                          child: const Text('Browse'),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
