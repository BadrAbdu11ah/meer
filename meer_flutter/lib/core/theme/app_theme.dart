import 'package:flutter/material.dart';
import 'package:meer_flutter/core/theme/order_status_colors.dart';

/// Builds the app's light and dark [ThemeData].
abstract final class AppTheme {
  static const Color brandRed = Color(0xFFD32F2F);

  /// Bundled Arabic font family (assets/fonts/, registered in pubspec.yaml).
  static const String fontFamily = 'Cairo';

  static ThemeData build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: brandRed,
          brightness: brightness,
        ).copyWith(
          // اللون الأساسي
          primary: brandRed,
          onPrimary: Colors.white,

          // الحاويات والأزرار الثانوية
          primaryContainer: const Color(0xFFB71C1C),
          onPrimaryContainer: Colors.white,

          secondary: brandRed,
          onSecondary: Colors.white,
          secondaryContainer: const Color(0xFFB71C1C),
          onSecondaryContainer: Colors.white,

          tertiary: brandRed,
          onTertiary: Colors.white,
          tertiaryContainer: const Color(0xFFB71C1C),
          onTertiaryContainer: Colors.white,

          // خلفيات محايدة بدل الدرجات الوردية
          surface: isDark ? const Color(0xFF121212) : const Color(0xFFF3F4F6),

          surfaceContainerLowest: isDark
              ? const Color(0xFF0A0A0A)
              : Colors.white,

          surfaceContainerLow: isDark
              ? const Color(0xFF1A1A1A)
              : const Color(0xFFF8F8F8),

          surfaceContainer: isDark
              ? const Color(0xFF222222)
              : const Color(0xFFF3F3F3),

          surfaceContainerHigh: isDark
              ? const Color(0xFF2A2A2A)
              : const Color(0xFFEEEEEE),

          surfaceContainerHighest: isDark
              ? const Color(0xFF333333)
              : const Color(0xFFE8E8E8),

          surfaceTint: Colors.transparent,
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: fontFamily,
      extensions: [
        isDark
            ? OrderStatusColors.dark(colorScheme)
            : OrderStatusColors.light(colorScheme),
      ],

      scaffoldBackgroundColor: colorScheme.surface,

      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(
          color: colorScheme.onPrimary,
        ),
      ),
    );
  }
}
