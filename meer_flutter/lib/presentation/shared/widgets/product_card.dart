import 'package:flutter/material.dart';
import 'package:meer_client/meer_client.dart';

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
    this.onSellerTap,
    this.onTap,
    this.isFavorite = false,
    this.isOwnProduct = false,
    this.onFavoriteTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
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
              child: SizedBox(
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _buildProductImage(product.imageUrl),

                    if (onFavoriteTap != null)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: IconButton.filledTonal(
                          tooltip: isFavorite
                              ? 'إزالة من المفضلة'
                              : 'إضافة إلى المفضلة',
                          onPressed: onFavoriteTap,
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: isFavorite
                                ? colors.primary
                                : Colors.black,
                          ),
                          icon: Icon(
                            isFavorite ? Icons.favorite : Icons.favorite_border,
                            color: isFavorite ? colors.primary : Colors.black,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: Text(
                        product.description?.trim().isNotEmpty == true
                            ? product.description!.trim()
                            : 'منتج منزلي',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // السعر يأخذ عرض البطاقة بالكامل.
                        SizedBox(
                          width: double.infinity,
                          child: Text(
                            '${product.price.toStringAsFixed(2)} ر.س',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                        if (onSellerTap != null) ...[
                          const SizedBox(height: 6),

                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: onSellerTap,
                              icon: const Icon(
                                Icons.storefront_outlined,
                                size: 17,
                              ),
                              label: Text(
                                sellerButtonLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: colors.primary,
                                backgroundColor: colors.primary.withValues(
                                  alpha: 0.06,
                                ),
                                side: BorderSide(
                                  color: colors.primary.withValues(alpha: 0.35),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 7,
                                ),
                                minimumSize: const Size(0, 42),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                visualDensity: VisualDensity.compact,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductImage(String? imageUrl) {
    final url = imageUrl?.trim();

    if (url == null || url.isEmpty) {
      return _imagePlaceholder();
    }

    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _imagePlaceholder(),
    );
  }

  Widget _imagePlaceholder() {
    return ColoredBox(
      color: Colors.grey.shade200,
      child: const Center(
        child: Icon(
          Icons.restaurant,
          size: 42,
          color: Colors.grey,
        ),
      ),
    );
  }
}
