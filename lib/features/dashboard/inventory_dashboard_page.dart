import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/route_names.dart';
import '../../core/models/product.dart';
import '../../core/providers/inventory_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/shimmer_card.dart';
import '../setup/product_setup_page.dart';

class InventoryDashboardPage extends ConsumerStatefulWidget {
  const InventoryDashboardPage({super.key});

  @override
  ConsumerState<InventoryDashboardPage> createState() => _InventoryDashboardPageState();
}

class _InventoryDashboardPageState extends ConsumerState<InventoryDashboardPage> {
  bool _isGridView = false;
  String _filter = 'all'; // all, low, out
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Product> _filterProducts(List<Product> products) {
    var filtered = products;
    
    // Search filter
    final search = _searchController.text.toLowerCase();
    if (search.isNotEmpty) {
      filtered = filtered.where((p) => 
          p.name.toLowerCase().contains(search)).toList();
    }
    
    // Category filter
    switch (_filter) {
      case 'low':
        return filtered.where((p) => p.isLowStock).toList();
      case 'out':
        return filtered.where((p) => p.isOutOfStock).toList();
      default:
        return filtered;
    }
  }

  Color _getStockColor(Product product, ThemeData theme) {
    if (product.isOutOfStock) return AppColors.error;
    if (product.isLowStock) return AppColors.warning;
    return AppColors.success;
  }

  @override
  Widget build(BuildContext context) {
    final inventoryAsync = ref.watch(inventoryProvider);
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Shop'),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () => context.push(RouteNames.notifications),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  child: const Text(
                    '2',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => context.push(RouteNames.settings),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: inventoryAsync.when(
        loading: () => const _DashboardShimmer(),
        error: (error, _) => ErrorState(
          message: error.toString(),
          onRetry: () => ref.invalidate(inventoryProvider),
        ),
        data: (products) {
          final filtered = _filterProducts(products);
          final lowStockCount = products.where((p) => p.isLowStock).length;
          
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(inventoryProvider);
            },
            child: CustomScrollView(
              slivers: [
                // Stats Cards
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        _StatCard(
                          icon: Icons.inventory_2,
                          value: products.length.toString(),
                          label: 'Products',
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 12),
                        _StatCard(
                          icon: Icons.warning_amber,
                          value: lowStockCount.toString(),
                          label: 'Low Stock',
                          color: lowStockCount > 0 ? AppColors.warning : AppColors.gray400,
                        ),
                        const SizedBox(width: 12),
                        const _StatCard(
                          icon: Icons.shopping_bag,
                          value: '12',
                          label: 'Orders Today',
                          color: AppColors.info,
                        ),
                      ],
                    ),
                  ),
                ),
                // Low stock alert
                if (lowStockCount > 0)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Dismissible(
                        key: const Key('low_stock_banner'),
                        child: MaterialBanner(
                          content: Text('$lowStockCount items are running low'),
                          leading: const Icon(Icons.warning, color: AppColors.warning),
                          actions: [
                            TextButton(
                              onPressed: () {
                                setState(() => _filter = 'low');
                              },
                              child: const Text('View all'),
                            ),
                          ],
                          backgroundColor: AppColors.warning.withValues(alpha: 0.1),
                        ),
                      ),
                    ),
                  ),
                // Search and filter
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        TextField(
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Search products...',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {});
                                    },
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            FilterChip(
                              label: const Text('All'),
                              selected: _filter == 'all',
                              onSelected: (_) => setState(() => _filter = 'all'),
                            ),
                            const SizedBox(width: 8),
                            FilterChip(
                              label: const Text('Low Stock'),
                              selected: _filter == 'low',
                              onSelected: (_) => setState(() => _filter = 'low'),
                            ),
                            const SizedBox(width: 8),
                            FilterChip(
                              label: const Text('Out of Stock'),
                              selected: _filter == 'out',
                              onSelected: (_) => setState(() => _filter = 'out'),
                            ),
                            const Spacer(),
                            IconButton(
                              icon: Icon(_isGridView ? Icons.list : Icons.grid_view),
                              onPressed: () => setState(() => _isGridView = !_isGridView),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                // Products list
                if (filtered.isEmpty)
                  SliverFillRemaining(
                    child: EmptyState(
                      message: 'No products found',
                      actionLabel: 'Add product',
                      onAction: () => _showAddProductSheet(context),
                    ),
                  )
                else if (_isGridView)
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverGrid(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.75,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final product = filtered[index];
                          return _ProductGridCard(
                            product: product,
                            stockColor: _getStockColor(product, theme),
                          );
                        },
                        childCount: filtered.length,
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final product = filtered[index];
                          return _ProductListTile(
                            product: product,
                            stockColor: _getStockColor(product, theme),
                          );
                        },
                        childCount: filtered.length,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddProductSheet(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddProductSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => const AddProductSheet(),
    ).then((product) {
      if (product != null) {
        ref.read(inventoryProvider.notifier).addProduct(product);
      }
    });
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, color: color),
              const SizedBox(height: 8),
              Text(
                value,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductListTile extends StatelessWidget {
  final Product product;
  final Color stockColor;

  const _ProductListTile({
    required this.product,
    required this.stockColor,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: stockColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text(
              product.quantity.toString(),
              style: TextStyle(
                color: stockColor,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ),
        title: Text(product.name),
        subtitle: Row(
          children: [
            Chip(
              label: Text(product.category),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            const SizedBox(width: 8),
            Text(product.unit),
          ],
        ),
        trailing: Text(
          '\$${product.price}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    );
  }
}

class _ProductGridCard extends StatelessWidget {
  final Product product;
  final Color stockColor;

  const _ProductGridCard({
    required this.product,
    required this.stockColor,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Center(
                child: Icon(
                  Icons.image,
                  color: Colors.grey.shade400,
                  size: 40,
                ),
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: Theme.of(context).textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: stockColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '${product.quantity} ${product.unit}',
                          style: TextStyle(
                            color: stockColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Text(
                        '\$${product.price}',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardShimmer extends StatelessWidget {
  const _DashboardShimmer();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: List.generate(3, (_) => const Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: ShimmerCard(height: 80),
              ),
            )),
          ),
          const SizedBox(height: 24),
          const ShimmerCard(height: 60),
          const SizedBox(height: 16),
          ...List.generate(5, (_) => const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: ShimmerCard(height: 80),
          )),
        ],
      ),
    );
  }
}
