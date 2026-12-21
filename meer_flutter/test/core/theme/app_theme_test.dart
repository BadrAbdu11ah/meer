import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:meer_flutter/core/theme/app_theme.dart';
import 'package:meer_flutter/core/theme/order_status_colors.dart';

void main() {
  group('AppTheme typography', () {
    const representativeStyles = [
      'displayLarge',
      'headlineMedium',
      'titleLarge',
      'titleMedium',
      'bodyLarge',
      'bodyMedium',
      'bodySmall',
      'labelLarge',
      'labelSmall',
    ];

    for (final brightness in Brightness.values) {
      test('$brightness textTheme uses the Cairo font family', () {
        final theme = AppTheme.build(brightness);
        final textTheme = theme.textTheme;

        for (final name in representativeStyles) {
          final style = switch (name) {
            'displayLarge' => textTheme.displayLarge,
            'headlineMedium' => textTheme.headlineMedium,
            'titleLarge' => textTheme.titleLarge,
            'titleMedium' => textTheme.titleMedium,
            'bodyLarge' => textTheme.bodyLarge,
            'bodyMedium' => textTheme.bodyMedium,
            'bodySmall' => textTheme.bodySmall,
            'labelLarge' => textTheme.labelLarge,
            'labelSmall' => textTheme.labelSmall,
            _ => throw StateError('unreachable'),
          };

          expect(
            style?.fontFamily,
            AppTheme.fontFamily,
            reason: '$brightness $name should use ${AppTheme.fontFamily}',
          );
        }
      });

      test('$brightness primaryTextTheme uses the Cairo font family', () {
        final theme = AppTheme.build(brightness);

        expect(
          theme.primaryTextTheme.bodyMedium?.fontFamily,
          AppTheme.fontFamily,
        );
        expect(
          theme.primaryTextTheme.titleLarge?.fontFamily,
          AppTheme.fontFamily,
        );
      });

      test('$brightness keeps Material 3 and color scheme intact', () {
        final theme = AppTheme.build(brightness);

        expect(theme.useMaterial3, isTrue);
        expect(theme.colorScheme.primary, AppTheme.brandRed);
        expect(theme.scaffoldBackgroundColor, theme.colorScheme.surface);
        expect(
          theme.appBarTheme.backgroundColor,
          theme.colorScheme.primary,
        );
        expect(
          theme.extension<OrderStatusColors>(),
          isNotNull,
          reason: '$brightness must keep the OrderStatusColors extension',
        );
      });
    }
  });

  group('Cairo font assets', () {
    const expectedAssets = [
      'assets/fonts/Cairo-Regular.ttf',
      'assets/fonts/Cairo-Medium.ttf',
      'assets/fonts/Cairo-SemiBold.ttf',
      'assets/fonts/Cairo-Bold.ttf',
      'assets/fonts/OFL.txt',
    ];

    test('font files exist on disk', () {
      for (final asset in expectedAssets) {
        expect(
          File(asset).existsSync(),
          isTrue,
          reason: '$asset must be bundled under assets/fonts/',
        );
      }
    });

    test('font files are registered in pubspec.yaml', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();

      expect(pubspec, contains('family: Cairo'));
      for (final asset in expectedAssets.where((a) => a.endsWith('.ttf'))) {
        expect(
          pubspec,
          contains(asset),
          reason: '$asset must be listed under the Cairo font family',
        );
      }
    });

    for (final asset in expectedAssets.where((a) => a.endsWith('.ttf'))) {
      testWidgets('$asset loads through the asset bundle', (tester) async {
        final data = await rootBundle.load(asset);
        final bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );

        expect(bytes, isNotEmpty);
        // TrueType font magic number.
        expect(
          Uint8List.fromList(bytes.sublist(0, 4)),
          Uint8List.fromList(const [0x00, 0x01, 0x00, 0x00]),
        );
      });
    }
  });
}
