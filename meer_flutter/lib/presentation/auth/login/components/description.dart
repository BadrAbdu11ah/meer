import 'package:flutter/material.dart';

class Description extends StatelessWidget {
  final ColorScheme colors;

  const Description({super.key, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Text(
      'سوق الأسر المنتجة',
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        fontSize: 16,
        color: colors.onSurfaceVariant,
      ),
      textAlign: TextAlign.center,
    );
  }
}
