import 'package:flutter/material.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/theme/app_radius.dart';
import 'package:meer_flutter/presentation/product_details/view/widgets/products_details_availability.dart';
import 'package:meer_flutter/presentation/product_details/view/widgets/products_details_description.dart';
import 'package:meer_flutter/presentation/product_details/view/widgets/products_details_image.dart';
import 'package:meer_flutter/presentation/product_details/view/widgets/products_details_price.dart';
import 'package:meer_flutter/presentation/product_details/view/widgets/products_details_seller_card.dart';

class ProductDetailsView extends StatelessWidget {
  const ProductDetailsView({
    super.key,
    required this.product,
    required this.sellerName,
    required this.onSellerTap,
  });

  final Product product;
  final String sellerName;
  final VoidCallback onSellerTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final description = product.description?.trim();
    final displaySellerName = sellerName.trim().isNotEmpty
        ? sellerName.trim()
        : 'أسرة منتجة';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // صورة المنتج وحالة التوفر.
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            child: SizedBox(
              height: 280,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ProductsDetailsImage(imageUrl: product.imageUrl),
                  if (Navigator.of(context).canPop())
                    PositionedDirectional(
                      top: 12,
                      start: 12,
                      child: CircleAvatar(
                        radius: 24,
                        backgroundColor: colors.surface,
                        child: IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: Icon(
                            Icons.arrow_back,
                            color: colors.onSurface,
                            size: 25,
                          ),
                        ),
                      ),
                    ),
                  PositionedDirectional(
                    top: 12,
                    end: 12,
                    child: ProductsDetailsAvailability(
                      isAvailable: product.isAvailable,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),
          // اسم المنتج.
          Text(
            product.name,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              height: 1.4,
            ),
          ),

          const SizedBox(height: 14),
          // السعر
          ProductsDetailsPrice(price: product.price.toStringAsFixed(2)),

          const SizedBox(height: 24),

          // بطاقة الأسرة المنتجة.
          ProductsDetailsSellerCard(
            onSellerTap: onSellerTap,
            displayName: displaySellerName,
          ),

          const SizedBox(height: 28),

          // وصف المنتج.
          ProductsDetailsDescription(
            description: description == null || description.isEmpty
                ? 'لا يوجد وصف لهذا المنتج حاليًا.'
                : description,
          ),
        ],
      ),
    );
  }
}
