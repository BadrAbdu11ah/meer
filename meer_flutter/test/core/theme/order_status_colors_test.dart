import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meer_flutter/core/theme/app_theme.dart';
import 'package:meer_flutter/core/theme/order_status_colors.dart';

void main() {
  const brandRed = Color(0xFFD32F2F);

  /// WCAG 2.x relative luminance of an sRGB color.
  double luminance(Color color) {
    double channel(double c) {
      return c <= 0.04045
          ? c / 12.92
          : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
    }

    return 0.2126 * channel(color.r) +
        0.7152 * channel(color.g) +
        0.0722 * channel(color.b);
  }

  /// Composites [foreground] at [alpha] over [background].
  Color composite(Color foreground, Color background, double alpha) {
    int mix(double f, double b) =>
        (f * alpha + b * (1 - alpha)).round().clamp(0, 255).toInt();

    return Color.fromARGB(
      255,
      mix(foreground.r * 255, background.r * 255),
      mix(foreground.g * 255, background.g * 255),
      mix(foreground.b * 255, background.b * 255),
    );
  }

  double contrastRatio(Color a, Color b) {
    final la = luminance(a);
    final lb = luminance(b);
    final lighter = la > lb ? la : lb;
    final darker = la > lb ? lb : la;
    return (lighter + 0.05) / (darker + 0.05);
  }

  /// Contrast of badge text ([text]) against the badge background the widget
  /// actually paints: the status color at 12% opacity over [backdrop].
  double badgeContrast(Color text, Color backdrop) {
    final badgeBackground = composite(text, backdrop, 0.12);
    return contrastRatio(text, badgeBackground);
  }

  const requiredStatuses = [
    'pending',
    'preparing',
    'ready',
    'delivering',
    'completed',
    'cancelled',
  ];

  group('OrderStatusColors factories', () {
    for (final brightness in Brightness.values) {
      final isDark = brightness == Brightness.dark;

      test('$brightness defines all five required status colors', () {
        final scheme = isDark
            ? const ColorScheme.dark()
            : const ColorScheme.light();
        final statusColors = isDark
            ? OrderStatusColors.dark(scheme)
            : OrderStatusColors.light(scheme);

        expect(statusColors.pending, isNot(equals(scheme.primary)));
        expect(statusColors.preparing, isNot(equals(scheme.primary)));
        expect(statusColors.ready, isNot(equals(scheme.primary)));
        expect(statusColors.completed, isNot(equals(scheme.primary)));
        expect(statusColors.cancelled, isNot(equals(scheme.error)));
        expect(statusColors.cancelled, isNot(equals(Colors.red)));

        // Every status color must be distinct where semantics differ.
        expect(
          {
            statusColors.pending,
            statusColors.preparing,
            statusColors.ready,
            statusColors.completed,
          }.length,
          4,
        );
      });

      test('$brightness badge text meets 4.5:1 contrast', () {
        final theme = AppTheme.build(brightness);
        final statusColors = theme.extension<OrderStatusColors>()!;

        // Badges sit inside cards; check the card container color and the
        // scaffold surface as the two plausible backdrops.
        final backdrops = [
          theme.colorScheme.surfaceContainerLow,
          theme.colorScheme.surface,
        ];

        for (final status in requiredStatuses) {
          final text = statusColors.forStatus(status);
          for (final backdrop in backdrops) {
            final ratio = badgeContrast(text, backdrop);
            expect(
              ratio,
              greaterThanOrEqualTo(4.5),
              reason:
                  '$brightness $status text ${text.toARGB32().toRadixString(16)} '
                  'on ${backdrop.toARGB32().toRadixString(16)} = '
                  '${ratio.toStringAsFixed(2)}:1',
            );
          }
        }
      });
    }
  });

  group('forStatus', () {
    final statusColors = OrderStatusColors.light(const ColorScheme.light());

    test('maps every known status', () {
      expect(statusColors.forStatus('pending'), statusColors.pending);
      expect(statusColors.forStatus('preparing'), statusColors.preparing);
      expect(statusColors.forStatus('ready'), statusColors.ready);
      expect(statusColors.forStatus('delivering'), statusColors.delivering);
      expect(statusColors.forStatus('completed'), statusColors.completed);
      expect(statusColors.forStatus('cancelled'), statusColors.cancelled);
    });

    test('falls back to a neutral color for unknown statuses', () {
      expect(statusColors.forStatus('shipped'), statusColors.unknown);
      expect(statusColors.forStatus(''), statusColors.unknown);
      expect(statusColors.forStatus('PENDING'), statusColors.unknown);
    });
  });

  group('missing-extension fallback', () {
    for (final brightness in Brightness.values) {
      testWidgets(
        'falls back to the $brightness variant when extension is absent',
        (tester) async {
          OrderStatusColors? resolved;
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(
                brightness: brightness,
                colorScheme: brightness == Brightness.dark
                    ? const ColorScheme.dark()
                    : const ColorScheme.light(),
              ),
              home: Scaffold(
                body: Builder(
                  builder: (context) {
                    resolved = OrderStatusColors.of(context);
                    return const SizedBox();
                  },
                ),
              ),
            ),
          );

          final scheme = brightness == Brightness.dark
              ? const ColorScheme.dark()
              : const ColorScheme.light();
          final expected = brightness == Brightness.dark
              ? OrderStatusColors.dark(scheme)
              : OrderStatusColors.light(scheme);

          expect(resolved, isNotNull);
          expect(resolved!.pending, expected.pending);
          expect(resolved!.preparing, expected.preparing);
          expect(resolved!.ready, expected.ready);
          expect(resolved!.completed, expected.completed);
          expect(resolved!.cancelled, expected.cancelled);
          expect(resolved!.unknown, expected.unknown);
        },
      );
    }
  });

  group('copyWith and lerp', () {
    final base = OrderStatusColors.light(const ColorScheme.light());

    test('copyWith replaces only provided fields', () {
      final updated = base.copyWith(completed: Colors.pink);

      expect(updated.completed, Colors.pink);
      expect(updated.pending, base.pending);
      expect(updated.cancelled, base.cancelled);
    });

    test('lerp interpolates every color', () {
      final other = base.copyWith(
        pending: Colors.black,
        preparing: Colors.black,
        ready: Colors.black,
        delivering: Colors.black,
        completed: Colors.black,
        cancelled: Colors.black,
        unknown: Colors.black,
      );

      final mid = base.lerp(other, 0.5);

      expect(mid.pending, Color.lerp(base.pending, Colors.black, 0.5));
      expect(mid.preparing, Color.lerp(base.preparing, Colors.black, 0.5));
      expect(mid.ready, Color.lerp(base.ready, Colors.black, 0.5));
      expect(mid.delivering, Color.lerp(base.delivering, Colors.black, 0.5));
      expect(mid.completed, Color.lerp(base.completed, Colors.black, 0.5));
      expect(mid.cancelled, Color.lerp(base.cancelled, Colors.black, 0.5));
      expect(mid.unknown, Color.lerp(base.unknown, Colors.black, 0.5));
    });

    test('lerp with null returns this', () {
      expect(base.lerp(null, 0.5), same(base));
    });
  });

  group('AppTheme.build registration', () {
    test('light theme registers OrderStatusColors', () {
      final theme = AppTheme.build(Brightness.light);

      expect(theme.extension<OrderStatusColors>(), isNotNull);
      expect(theme.colorScheme.primary, brandRed);
    });

    test('dark theme registers OrderStatusColors', () {
      final theme = AppTheme.build(Brightness.dark);

      expect(theme.extension<OrderStatusColors>(), isNotNull);
      expect(theme.colorScheme.primary, brandRed);
    });

    test('delivering uses dedicated accessible red shades', () {
      final light = AppTheme.build(
        Brightness.light,
      ).extension<OrderStatusColors>()!;
      final dark = AppTheme.build(
        Brightness.dark,
      ).extension<OrderStatusColors>()!;

      expect(light.delivering, const Color(0xFFB71C1C));
      expect(dark.delivering, const Color(0xFFFF5252));
      expect(light.delivering, isNot(brandRed));
      expect(dark.delivering, isNot(brandRed));
    });
  });
}
