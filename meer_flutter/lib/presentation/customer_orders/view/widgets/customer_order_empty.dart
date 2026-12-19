import 'package:flutter/material.dart';

class CustomerOrderEmpty extends StatelessWidget {
  const CustomerOrderEmpty({
    super.key,
    this.onExploreProducts,
  });

  /// Invoked by the "استكشف المنتجات" button. Provided by `MainScreen`,
  /// which owns the home tab and its bloc.
  final VoidCallback? onExploreProducts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.receipt_long_outlined,
                size: 44,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'لا توجد طلبات حتى الآن.',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'لم تقم بأي طلب بعد. تصفّح المنتجات واطلب من الأسر المحلية، '
              'وستظهر طلباتك هنا مع حالة كل طلب.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onExploreProducts,
              icon: const Icon(Icons.storefront_outlined),
              label: const Text('استكشف المنتجات'),
            ),
          ],
        ),
      ),
    );
  }
}
