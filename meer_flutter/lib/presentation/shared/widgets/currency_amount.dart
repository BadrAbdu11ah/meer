import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:meer_flutter/core/constant/app_svg_asset.dart';

class CurrencyAmount extends StatelessWidget {
  const CurrencyAmount({
    super.key,
    required this.amount,
    this.style,
    this.iconHeight = 17,
    this.iconColor,
  });

  final String amount;
  final TextStyle? style;
  final double iconHeight;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final color =
        iconColor ?? style?.color ?? Theme.of(context).colorScheme.onSurface;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$amount ', style: style),
        SvgPicture.asset(
          AppSvgAsset.riyal,
          height: iconHeight,
          colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
          errorBuilder: (context, error, stackTrace) =>
              Icon(Icons.broken_image, size: iconHeight),
        ),
      ],
    );
  }
}
