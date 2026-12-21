import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:meer_flutter/presentation/shared/widgets/app_image_placeholder.dart';

/// Network image backed by [CachedNetworkImage] (memory + disk cache).
///
/// Shows [AppImagePlaceholder] while loading and on error. Pass
/// [memCacheWidth] in logical pixels (defaults to [width], or the screen
/// width for full-width images) so decoded images are downscaled to the
/// displayed size.
class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.placeholderIcon = Icons.restaurant,
    this.placeholderIconSize = 42,
    this.errorIcon,
    this.memCacheWidth,
  });

  final String imageUrl;
  final BoxFit fit;
  final double? width;
  final double? height;
  final IconData placeholderIcon;
  final double placeholderIconSize;

  /// Icon shown when loading fails. Defaults to [placeholderIcon].
  final IconData? errorIcon;

  /// Displayed width in logical pixels used to size the in-memory cache
  /// entry. Defaults to [width], or the screen width when [width] is
  /// [double.infinity].
  final double? memCacheWidth;

  @override
  Widget build(BuildContext context) {
    var cacheWidth = memCacheWidth ?? width;
    if (cacheWidth == null && width == double.infinity) {
      cacheWidth = MediaQuery.sizeOf(context).width;
    }

    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    final memCacheWidthPx = cacheWidth == null || !cacheWidth.isFinite
        ? null
        : (cacheWidth * devicePixelRatio).round();

    Widget placeholder(IconData icon) => AppImagePlaceholder(
      icon: icon,
      iconSize: placeholderIconSize,
    );

    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: fit,
      width: width,
      height: height,
      memCacheWidth: memCacheWidthPx,
      placeholder: (_, _) => placeholder(placeholderIcon),
      errorWidget: (_, _, _) => placeholder(errorIcon ?? placeholderIcon),
    );
  }
}
