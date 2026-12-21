import 'package:flutter/material.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/shared/widgets/product_card/widgets/product_card_price.dart';
import 'package:meer_flutter/presentation/shared/widgets/product_card/widgets/product_card_seller_button.dart';

class ProductCardDetails extends StatelessWidget {
  const ProductCardDetails({
    super.key,
    required this.product,
    required this.sellerButtonLabel,
    required this.onSellerTap,
  });

  final Product product;
  final String sellerButtonLabel;
  final VoidCallback? onSellerTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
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
              style: theme.textTheme.bodyMedium?.copyWith(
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
              ProductCardPrice(price: product.price),
              if (onSellerTap != null) ...[
                const SizedBox(height: 6),
                ProductCardSellerButton(
                  label: sellerButtonLabel,
                  onPressed: onSellerTap!,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
