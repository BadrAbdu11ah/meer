import 'package:flutter/material.dart';

class Logo extends StatelessWidget {
  const Logo({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 88,
          height: 88,
          child: Image.asset(
            'assets/images/meer_logo.png',
            fit: BoxFit.contain,
            semanticLabel: 'شعار مير',
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
