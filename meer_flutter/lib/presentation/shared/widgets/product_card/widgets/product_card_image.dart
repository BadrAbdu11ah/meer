import 'package:flutter/material.dart';
import 'package:meer_flutter/presentation/shared/widgets/product_card/widgets/product_card_favorite_button.dart';

class ProductCardImage extends StatelessWidget {
  const ProductCardImage({
    super.key,
    required this.imageUrl,
    required this.isFavorite,
    required this.onFavoriteTap,
  });

  final String? imageUrl;
  final bool isFavorite;
  final VoidCallback? onFavoriteTap;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim();

    return SizedBox(
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (url == null || url.isEmpty)
            _imagePlaceholder(context)
          else
            Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _imagePlaceholder(context),
            ),
          if (onFavoriteTap != null)
            PositionedDirectional(
              top: 8,
              end: 8,
              child: ProductCardFavoriteButton(
                isFavorite: isFavorite,
                onPressed: onFavoriteTap!,
              ),
            ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ColoredBox(
      color: colors.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.restaurant,
          size: 42,
          color: colors.onSurfaceVariant,
        ),
      ),
    );
  }
}
