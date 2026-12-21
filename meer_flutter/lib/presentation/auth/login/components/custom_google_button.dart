import 'package:flutter/material.dart';
import 'package:meer_flutter/core/constant/app_svg_asset.dart';
import 'package:meer_flutter/core/theme/app_radius.dart';
import 'package:flutter_svg/svg.dart';

class CustomGoogleButton extends StatelessWidget {
  final String title;
  final ColorScheme colors;
  final void Function() onGoogle;

  const CustomGoogleButton({
    super.key,
    required this.colors,
    required this.title,
    required this.onGoogle,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onGoogle,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
          side: BorderSide(
            color: colors.outline.withValues(alpha: 0.5),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center, // محاذاة النص في المنتصف
          children: [
            Text(title), // النص
            SvgPicture.asset(
              AppSvgAsset.google, // أيقونة جوجل
              height: 20, // ارتفاع الأيقونة
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.broken_image,
              ), // البديل عند خطأ التحميل
            ),
          ],
        ),
      ),
    );
  }
}
