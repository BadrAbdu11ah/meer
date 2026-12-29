import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:meer_flutter/core/constant/app_svg_asset.dart';

class ProductCardPrice extends StatelessWidget {
  const ProductCardPrice({
    super.key,
    required this.price,
  });

  final double price;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SizedBox(
      width: double.infinity,
      child: Row(
        children: [
          Flexible(
            fit: FlexFit.loose,
            child: Text(
              price.toStringAsFixed(2),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 4),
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
    );
  }
}
