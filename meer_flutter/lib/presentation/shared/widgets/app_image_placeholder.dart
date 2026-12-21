import 'package:flutter/material.dart';

/// Theme-aware placeholder shown while a product image is missing or fails
/// to load. Uses [ColorScheme.surfaceContainerHighest] for the background and
/// [ColorScheme.onSurfaceVariant] for the icon so it adapts to light and dark
/// themes.
class AppImagePlaceholder extends StatelessWidget {
  const AppImagePlaceholder({
    super.key,
    this.icon = Icons.restaurant,
    this.iconSize = 42,
  });

  final IconData icon;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ColoredBox(
      color: colors.surfaceContainerHighest,
      child: Center(
        child: Icon(
          icon,
          size: iconSize,
          color: colors.onSurfaceVariant,
        ),
      ),
    );
  }
}
