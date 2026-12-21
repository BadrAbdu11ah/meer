import 'package:flutter/material.dart';
import 'package:meer_flutter/core/theme/app_theme.dart';
import 'package:pinput/pinput.dart';

/// Theme-aware [PinTheme] set for Pinput fields (OTP entry).
///
/// Resolves every color from the ambient [ColorScheme] so pin fields adapt to
/// both light and dark themes, and uses the bundled Cairo font family.
/// Obtain an instance with [AppPinThemes.of].
class AppPinThemes {
  const AppPinThemes._({
    required this.defaultTheme,
    required this.focusedTheme,
    required this.submittedTheme,
    required this.followingTheme,
    required this.disabledTheme,
    required this.errorTheme,
  });

  /// Resting/empty pin field.
  final PinTheme defaultTheme;

  /// Pin field that currently holds the input cursor.
  final PinTheme focusedTheme;

  /// Pin field that already contains a digit.
  final PinTheme submittedTheme;

  /// Pin fields after the active one.
  final PinTheme followingTheme;

  /// Pin fields while the whole input is disabled.
  final PinTheme disabledTheme;

  /// Pin fields while the input is in an error state.
  final PinTheme errorTheme;

  static const double fieldSize = 56;
  static const double fieldRadius = 10;
  static const double fontSize = 20;

  static AppPinThemes of(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return AppPinThemes._(
      defaultTheme: _pinTheme(
        colors,
        borderColor: colors.outlineVariant,
      ),
      focusedTheme: _pinTheme(
        colors,
        borderColor: colors.primary,
        borderWidth: 2,
      ),
      submittedTheme: _pinTheme(
        colors,
        borderColor: colors.primary,
        borderWidth: 2,
        fill: colors.primaryContainer.withValues(alpha: 0.15),
      ),
      followingTheme: _pinTheme(
        colors,
        borderColor: colors.outlineVariant,
      ),
      disabledTheme: _pinTheme(
        colors,
        borderColor: colors.outlineVariant,
        textColor: colors.onSurfaceVariant,
      ),
      errorTheme: _pinTheme(
        colors,
        borderColor: colors.error,
        borderWidth: 2,
        fill: colors.errorContainer.withValues(alpha: 0.15),
      ),
    );
  }

  static PinTheme _pinTheme(
    ColorScheme colors, {
    required Color borderColor,
    double borderWidth = 1,
    Color? fill,
    Color? textColor,
  }) {
    return PinTheme(
      width: fieldSize,
      height: fieldSize,
      textStyle: TextStyle(
        color: textColor ?? colors.onSurface,
        fontSize: fontSize,
        fontWeight: FontWeight.bold,
        fontFamily: AppTheme.fontFamily,
      ),
      decoration: BoxDecoration(
        color: fill ?? colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(fieldRadius),
        border: Border.all(color: borderColor, width: borderWidth),
      ),
    );
  }
}
