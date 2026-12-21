import 'package:flutter/material.dart';
import 'package:meer_flutter/core/theme/app_radius.dart';

class ProductsDetailsAvailability extends StatelessWidget {
  final bool isAvailable;
  const ProductsDetailsAvailability({super.key, required this.isAvailable});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final background = isAvailable
        ? Colors.green.withValues(alpha: 0.9)
        : colors.error;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isAvailable ? Icons.check_circle_outline : Icons.block_outlined,
            size: 16,
            color: Colors.white,
          ),
          const SizedBox(width: 6),
          Text(
            isAvailable ? 'متاح للبيع' : 'غير متاح',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
