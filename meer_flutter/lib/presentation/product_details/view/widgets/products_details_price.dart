import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:meer_flutter/core/constant/app_svg_asset.dart';
import 'package:meer_flutter/core/theme/app_radius.dart';

class ProductsDetailsPrice extends StatelessWidget {
  final String price;
  const ProductsDetailsPrice({super.key, required this.price});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: colors.primary.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.sell_outlined,
            color: colors.primary,
          ),
          const SizedBox(width: 10),
          Text(
            'السعر',
            style: theme.textTheme.titleMedium?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Text(
                '$price ',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SvgPicture.asset(
                AppSvgAsset.riyal,
                height: 20,
                colorFilter: ColorFilter.mode(
                  colors.primary,
                  BlendMode.srcIn,
                ),
                errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.broken_image),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
