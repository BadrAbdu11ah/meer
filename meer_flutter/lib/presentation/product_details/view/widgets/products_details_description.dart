import 'package:flutter/material.dart';
import 'package:meer_flutter/core/theme/app_radius.dart';

class ProductsDetailsDescription extends StatelessWidget {
  final String description;
  const ProductsDetailsDescription({super.key, required this.description});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(
          alpha: 0.45,
        ),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                Icons.notes_outlined,
                color: colors.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'وصف المنتج',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          Text(
            description,
            style: theme.textTheme.bodyLarge?.copyWith(
              height: 1.8,
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
