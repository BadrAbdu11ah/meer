import 'package:flutter/material.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/theme/app_radius.dart';
import 'package:meer_flutter/presentation/shared/widgets/app_image_placeholder.dart';
import 'package:meer_flutter/presentation/shared/widgets/app_network_image.dart';

class SellerProductImage extends StatelessWidget {
  final Product product;
  const SellerProductImage({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.xs),
      child: SizedBox(
        width: 92,
        height: 100,
        child: _buildImage(product.imageUrl),
      ),
    );
  }

  Widget _buildImage(String? imageUrl) {
    if (imageUrl == null || imageUrl.trim().isEmpty) {
      return const AppImagePlaceholder(iconSize: 36);
    }

    return AppNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.cover,
      placeholderIconSize: 36,
      errorIcon: Icons.image_not_supported_outlined,
      memCacheWidth: 92,
    );
  }
}
