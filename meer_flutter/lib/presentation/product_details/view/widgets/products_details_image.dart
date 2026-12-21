import 'package:flutter/material.dart';
import 'package:meer_flutter/presentation/shared/widgets/app_image_placeholder.dart';
import 'package:meer_flutter/presentation/shared/widgets/app_network_image.dart';

class ProductsDetailsImage extends StatelessWidget {
  final String? imageUrl;
  const ProductsDetailsImage({super.key, this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim();

    if (url == null || url.isEmpty) {
      return const AppImagePlaceholder(iconSize: 64);
    }
    return AppNetworkImage(
      imageUrl: url,
      width: double.infinity,
      fit: BoxFit.cover,
      placeholderIconSize: 64,
    );
  }
}
