import 'package:flutter/material.dart';
import 'package:meer_flutter/presentation/shared/widgets/app_image_placeholder.dart';

class ProductsDetailsImage extends StatelessWidget {
  final String? imageUrl;
  const ProductsDetailsImage({super.key, this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim();

    if (url == null || url.isEmpty) {
      return const AppImagePlaceholder(iconSize: 64);
    }
    return Image.network(
      url,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const AppImagePlaceholder(iconSize: 64),
    );
  }
}
