import 'package:flutter/material.dart';
import 'package:meer_flutter/core/theme/app_radius.dart';
import 'package:meer_flutter/presentation/shared/widgets/product_card/product_card.dart';

/// Static loading placeholder shaped like [ProductCard]. Uses
/// [ColorScheme.surfaceContainerHighest] blocks; no animation.
class ProductCardSkeleton extends StatelessWidget {
  const ProductCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      clipBehavior: Clip.antiAlias,
      color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: isDark ? 0 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        side: BorderSide(
          color: isDark ? const Color(0xFF3A3A3A) : const Color(0xFFE5E7EB),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: ColoredBox(color: colors.surfaceContainerHighest),
          ),
          Expanded(
            flex: 5,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SkeletonLine(
                    widthFactor: 0.7,
                    height: 16,
                    color: colors.surfaceContainerHighest,
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: _SkeletonBlock(
                      color: colors.surfaceContainerHighest,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _SkeletonLine(
                    widthFactor: 0.5,
                    height: 18,
                    color: colors.surfaceContainerHighest,
                  ),
                  const SizedBox(height: 6),
                  _SkeletonLine(
                    widthFactor: 1,
                    height: 38,
                    color: colors.surfaceContainerHighest,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Block that expands to fill its parent — used for the flexible
/// description zone so the card never overflows vertically.
class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
    );
  }
}

class _SkeletonLine extends StatelessWidget {
  const _SkeletonLine({
    this.widthFactor,
    required this.height,
    required this.color,
  });

  final double? widthFactor;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth * (widthFactor ?? 1);
        return Container(
          width: w,
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(AppRadius.xs),
          ),
        );
      },
    );
  }
}

/// Shrink-wrapped grid of [ProductCardSkeleton]s matching the real
/// [ProductCard] grid delegate. Use inside scrollable parents (e.g. the
/// home [ListView]).
class ProductGridSkeleton extends StatelessWidget {
  const ProductGridSkeleton({super.key, this.itemCount = 6});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: itemCount,
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 240,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: productCardAspectRatioFor(context),
        ),
        itemBuilder: (_, _) => const ProductCardSkeleton(),
      ),
    );
  }
}

/// Sliver variant of [ProductGridSkeleton] for [CustomScrollView] parents
/// (e.g. search results).
class ProductGridSliverSkeleton extends StatelessWidget {
  const ProductGridSliverSkeleton({super.key, this.itemCount = 6});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.all(16),
      sliver: SliverGrid(
        delegate: SliverChildBuilderDelegate(
          (_, _) => const ProductCardSkeleton(),
          childCount: itemCount,
        ),
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 240,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: productCardAspectRatioFor(context),
        ),
      ),
    );
  }
}
