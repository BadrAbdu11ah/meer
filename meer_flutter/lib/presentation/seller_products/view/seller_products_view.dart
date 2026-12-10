import 'package:flutter/material.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/seller_products/view/widgets/seller_product_card.dart';
import 'package:meer_flutter/presentation/seller_products/view/widgets/seller_products_empty_state.dart';

class SellerProductsView extends StatelessWidget {
  final List<Product> products;
  final Set<int> updatingProductIds;
  final ValueChanged<Product> onEdit;
  final ValueChanged<int> onDeleteRequested;
  final void Function(int productId, bool isAvailable) onAvailabilityChanged;
  final bool hasMore;
  final bool isLoadingMore;
  final String? paginationError;
  final VoidCallback onLoadMore;

  const SellerProductsView({
    super.key,
    required this.products,
    required this.updatingProductIds,
    required this.onAvailabilityChanged,
    required this.onEdit,
    required this.onDeleteRequested,
    required this.hasMore,
    required this.isLoadingMore,
    required this.paginationError,
    required this.onLoadMore,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (products.isEmpty) {
      return SellerProductsEmptyState(theme: theme, colors: colors);
    }

    final footerCount = isLoadingMore || paginationError != null ? 1 : 0;
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is ScrollUpdateNotification &&
            notification.metrics.pixels >=
                notification.metrics.maxScrollExtent - 400 &&
            hasMore &&
            !isLoadingMore &&
            paginationError == null) {
          onLoadMore();
        }
        return false;
      },
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: products.length + footerCount,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index >= products.length) {
            if (isLoadingMore) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            return TextButton.icon(
              onPressed: onLoadMore,
              icon: const Icon(Icons.refresh),
              label: Text(paginationError ?? ''),
            );
          }
          final product = products[index];
          final isUpdating =
              product.id != null && updatingProductIds.contains(product.id);

          return SellerProductCard(
            key: ValueKey(product.id),
            product: product,
            theme: theme,
            colors: colors,
            isUpdating: isUpdating,
            onAvailabilityChanged: onAvailabilityChanged,
            onEdit: onEdit,
            onDeleteRequested: onDeleteRequested,
          );
        },
      ),
    );
  }
}
