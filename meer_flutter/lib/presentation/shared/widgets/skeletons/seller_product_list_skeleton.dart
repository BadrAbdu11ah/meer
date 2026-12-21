import 'package:flutter/material.dart';
import 'package:meer_flutter/core/theme/app_radius.dart';

/// Static loading placeholder resembling [SellerProductCard] rows.
/// Uses [ColorScheme.surfaceContainerHighest] blocks; no animation.
class SellerProductListSkeleton extends StatelessWidget {
  const SellerProductListSkeleton({super.key, this.itemCount = 5});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ExcludeSemantics(
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, _) => Card(
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.xs),
                  child: const SizedBox(
                    width: 92,
                    height: 100,
                    child: _SkeletonBlock(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SkeletonBlock(
                        width: 140,
                        height: 18,
                        color: colors.surfaceContainerHighest,
                      ),
                      const SizedBox(height: 8),
                      _SkeletonBlock(
                        height: 12,
                        color: colors.surfaceContainerHighest,
                      ),
                      const SizedBox(height: 4),
                      _SkeletonBlock(
                        width: 180,
                        height: 12,
                        color: colors.surfaceContainerHighest,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _SkeletonBlock(
                            width: 90,
                            height: 16,
                            color: colors.surfaceContainerHighest,
                          ),
                          const Spacer(),
                          _SkeletonBlock(
                            width: 44,
                            height: 24,
                            color: colors.surfaceContainerHighest,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _SkeletonBlock(
                        width: 140,
                        height: 36,
                        color: colors.surfaceContainerHighest,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({this.width, this.height, this.color});

  final double? width;
  final double? height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color ?? Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
    );
  }
}
