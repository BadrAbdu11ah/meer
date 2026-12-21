import 'package:flutter/material.dart';

class SellerOrderEmpty extends StatelessWidget {
  const SellerOrderEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inbox_outlined,
              size: 64,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'لا توجد طلبات واردة حاليًا.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'ستظهر طلبات عملائك هنا عند استلام طلب جديد،\n'
              'وسيتطلب كل طلب جديد قرارًا منك.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
