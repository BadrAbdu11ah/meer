import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meer_flutter/core/theme/app_pin_themes.dart';
import 'package:meer_flutter/core/theme/app_theme.dart';
import 'package:pinput/pinput.dart';

void main() {
  Future<AppPinThemes> pumpThemes(
    WidgetTester tester,
    Brightness brightness,
  ) async {
    late AppPinThemes themes;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(brightness),
        home: Scaffold(
          body: Builder(
            builder: (context) {
              themes = AppPinThemes.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    return themes;
  }

  Color? fillOf(PinTheme theme) => theme.decoration?.color;

  Border? borderOf(PinTheme theme) {
    final border = theme.decoration?.border;
    return border is Border ? border : null;
  }

  for (final brightness in Brightness.values) {
    final isDark = brightness == Brightness.dark;
    final label = isDark ? 'dark' : 'light';

    testWidgets('default pin theme uses $label scheme colors', (tester) async {
      final themes = await pumpThemes(tester, brightness);
      final colors = AppTheme.build(brightness).colorScheme;
      final theme = themes.defaultTheme;

      expect(theme.width, AppPinThemes.fieldSize);
      expect(theme.height, AppPinThemes.fieldSize);
      expect(fillOf(theme), colors.surfaceContainerHighest);
      expect(theme.textStyle?.color, colors.onSurface);
      expect(theme.textStyle?.fontFamily, AppTheme.fontFamily);
      expect(theme.textStyle?.fontSize, AppPinThemes.fontSize);
      expect(borderOf(theme)?.top.color, colors.outlineVariant);
    });

    testWidgets('focused pin theme highlights with primary border', (
      tester,
    ) async {
      final themes = await pumpThemes(tester, brightness);
      final colors = AppTheme.build(brightness).colorScheme;
      final border = borderOf(themes.focusedTheme);

      expect(border?.top.color, colors.primary);
      expect(border?.top.width, 2);
      expect(themes.focusedTheme.textStyle?.color, colors.onSurface);
    });

    testWidgets('submitted pin theme marks filled fields', (tester) async {
      final themes = await pumpThemes(tester, brightness);
      final colors = AppTheme.build(brightness).colorScheme;
      final theme = themes.submittedTheme;

      expect(borderOf(theme)?.top.color, colors.primary);
      expect(
        fillOf(theme),
        colors.primaryContainer.withValues(alpha: 0.15),
      );
    });

    testWidgets('following and disabled pin themes stay neutral', (
      tester,
    ) async {
      final themes = await pumpThemes(tester, brightness);
      final colors = AppTheme.build(brightness).colorScheme;

      expect(
        borderOf(themes.followingTheme)?.top.color,
        colors.outlineVariant,
      );
      expect(themes.followingTheme.textStyle?.color, colors.onSurface);
      expect(
        borderOf(themes.disabledTheme)?.top.color,
        colors.outlineVariant,
      );
      expect(
        themes.disabledTheme.textStyle?.color,
        colors.onSurfaceVariant,
      );
    });

    testWidgets('error pin theme uses the scheme error color', (
      tester,
    ) async {
      final themes = await pumpThemes(tester, brightness);
      final colors = AppTheme.build(brightness).colorScheme;

      expect(borderOf(themes.errorTheme)?.top.color, colors.error);
      expect(borderOf(themes.errorTheme)?.top.width, 2);
      expect(
        fillOf(themes.errorTheme),
        colors.errorContainer.withValues(alpha: 0.15),
      );
    });

    testWidgets('pin text uses the Cairo font family in $label theme', (
      tester,
    ) async {
      final themes = await pumpThemes(tester, brightness);

      for (final theme in [
        themes.defaultTheme,
        themes.focusedTheme,
        themes.submittedTheme,
        themes.followingTheme,
        themes.disabledTheme,
        themes.errorTheme,
      ]) {
        expect(theme.textStyle?.fontFamily, AppTheme.fontFamily);
      }
    });
  }
}
