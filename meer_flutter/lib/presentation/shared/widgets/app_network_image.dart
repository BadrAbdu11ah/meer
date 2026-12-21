import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:meer_flutter/presentation/shared/widgets/app_image_placeholder.dart';

/// Network image backed by [CachedNetworkImage] (memory + disk cache).
///
/// Shows [AppImagePlaceholder] while loading and on error. The in-memory
/// cache entry is sized from [memCacheWidth] (explicit, in logical pixels),
/// then a finite [width], then the available parent width, falling back to
/// the screen width when the parent is unbounded.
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
  /// entry. Takes precedence over [width] and parent constraints.
  final double? memCacheWidth;

  static bool _isUsableWidth(double? width) =>
      width != null && width.isFinite && width > 0;

  double? _resolveCacheWidth(
    BuildContext context,
    BoxConstraints constraints,
  ) {
    if (_isUsableWidth(memCacheWidth)) return memCacheWidth;
    if (_isUsableWidth(width)) return width;
    if (_isUsableWidth(constraints.maxWidth)) {
      return constraints.maxWidth;
    }

    final screenWidth = MediaQuery.sizeOf(context).width;
    return _isUsableWidth(screenWidth) ? screenWidth : null;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cacheWidth = _resolveCacheWidth(context, constraints);
        final physicalWidth = cacheWidth == null
            ? null
            : (cacheWidth * MediaQuery.devicePixelRatioOf(context)).round();
        final memCacheWidthPx = physicalWidth != null && physicalWidth > 0
            ? physicalWidth
            : null;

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
      },
    );
  }
}
