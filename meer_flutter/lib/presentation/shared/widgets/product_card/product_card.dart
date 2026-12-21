import 'package:flutter/material.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/shared/widgets/product_card/widgets/product_card_details.dart';
import 'package:meer_flutter/presentation/shared/widgets/product_card/widgets/product_card_image.dart';

const double productCardAspectRatio = 0.68;

class ProductCard extends StatelessWidget {
  final Product product;
  final String? sellerName;
  final bool isFavorite;
  final bool isOwnProduct;
  final VoidCallback? onSellerTap;
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteTap;

  const ProductCard({
    super.key,
    required this.product,
    this.sellerName,
    this.isFavorite = false,
    this.isOwnProduct = false,
    this.onSellerTap,
    this.onTap,
    this.onFavoriteTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final normalizedSellerName = sellerName?.trim();

    final sellerButtonLabel = isOwnProduct
        ? 'صفحة أسرتك'
        : normalizedSellerName != null && normalizedSellerName.isNotEmpty
        ? normalizedSellerName
        : 'عرض صفحة الأسرة';

    return Card(
      clipBehavior: Clip.antiAlias,
      color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: isDark ? 0 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isDark ? const Color(0xFF3A3A3A) : const Color(0xFFE5E7EB),
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 4,
              child: ProductCardImage(
                imageUrl: product.imageUrl,
                isFavorite: isFavorite,
                onFavoriteTap: onFavoriteTap,
              ),
            ),
            Expanded(
              flex: 5,
              child: ProductCardDetails(
                product: product,
                sellerButtonLabel: sellerButtonLabel,
                onSellerTap: onSellerTap,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
