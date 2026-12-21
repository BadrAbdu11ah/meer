import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meer_flutter/presentation/auth/verify_otp/view/verify_otp_view.dart';
import 'package:meer_flutter/presentation/shared/widgets/product_card/widgets/product_card_image.dart';
import 'package:pinput/pinput.dart';

void main() {
  const lightColors = ColorScheme.light(
    surfaceContainerHighest: Color(0xFFE4E7EB),
    onSurface: Color(0xFF202124),
    onSurfaceVariant: Color(0xFF555B63),
  );

  const darkColors = ColorScheme.dark(
    surfaceContainerHighest: Color(0xFF353A40),
    onSurface: Color(0xFFF1F3F4),
    onSurfaceVariant: Color(0xFFBDC3CA),
  );

  for (final brightness in Brightness.values) {
    final colors = brightness == Brightness.dark ? darkColors : lightColors;

    testWidgets('product image placeholder follows $brightness theme', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(colorScheme: colors),
          home: const Scaffold(
            body: SizedBox(
              height: 120,
              child: ProductCardImage(
                imageUrl: null,
                isFavorite: false,
                onFavoriteTap: null,
              ),
            ),
          ),
        ),
      );

      final placeholder = tester.widget<ColoredBox>(
        find.descendant(
          of: find.byType(ProductCardImage),
          matching: find.byType(ColoredBox),
        ),
      );
      final icon = tester.widget<Icon>(find.byIcon(Icons.restaurant));

      expect(placeholder.color, colors.surfaceContainerHighest);
      expect(icon.color, colors.onSurfaceVariant);
    });

    testWidgets('OTP pin fields follow $brightness theme', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(colorScheme: colors),
          home: Scaffold(
            body: VerifyOtpView(
              phone: '500000000',
              isLoading: false,
              isSendingOtp: false,
              codeSentAt: DateTime.utc(2000),
              onResendOtp: () {},
              now: DateTime.now,
              colors: colors,
            ),
          ),
        ),
      );

      final pinInput = tester.widget<Pinput>(find.byType(Pinput));
      final pinTheme = pinInput.defaultPinTheme!;
      final decoration = pinTheme.decoration as BoxDecoration;

      expect(decoration.color, colors.surfaceContainerHighest);
      expect(pinTheme.textStyle?.color, colors.onSurface);
    });
  }
}
