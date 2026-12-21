import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meer_flutter/core/theme/app_theme.dart';
import 'package:meer_flutter/presentation/account/view/widgets/account_action_tile.dart';
import 'package:meer_flutter/presentation/checkout/view/widgets/checkout_fulfillment_section.dart';
import 'package:meer_flutter/presentation/seller_setup/view/widgets/seller_delivery_section.dart';

/// ListTile-family titles inherit bodyLarge metrics in Material 3
/// (fontSize 16, letterSpacing 0.5, height 1.50). A titleMedium base would
/// resolve letterSpacing to 0.15 instead.
void _expectListTileTitleStyle(TextStyle? style, FontWeight weight) {
  expect(style, isNotNull);
  expect(style!.fontFamily, AppTheme.fontFamily);
  expect(style.fontSize, 16);
  expect(style.fontWeight, weight);
  expect(style.letterSpacing, 0.5);
  expect(style.height, 1.50);
}

void main() {
  Future<void> pump(WidgetTester tester, Widget child) {
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(Brightness.light),
        home: Scaffold(body: child),
      ),
    );
  }

  testWidgets('AccountActionTile title uses bodyLarge metrics', (
    tester,
  ) async {
    await pump(
      tester,
      const AccountActionTile(
        icon: Icons.receipt_long_outlined,
        title: 'طلباتي',
        onTap: _noop,
      ),
    );

    final text = tester.widget<Text>(find.text('طلباتي'));
    _expectListTileTitleStyle(text.style, FontWeight.bold);
  });

  testWidgets('CheckoutFulfillmentSection radio titles use bodyLarge metrics', (
    tester,
  ) async {
    await pump(
      tester,
      CheckoutFulfillmentSection(
        fulfillmentMethod: 'pickup',
        sellerOffersDelivery: true,
        sellerDeliveryFee: 0,
        isSubmitting: false,
        onChanged: (_) {},
      ),
    );

    for (final label in ['الاستلام من الأسرة', 'التوصيل إلى موقعي']) {
      final text = tester.widget<Text>(find.text(label));
      _expectListTileTitleStyle(text.style, FontWeight.w600);
    }
  });

  testWidgets('SellerDeliverySection switch title uses bodyLarge metrics', (
    tester,
  ) async {
    await pump(
      tester,
      SellerDeliverySection(
        offersDelivery: true,
        deliveryFeeController: TextEditingController(),
        onOffersDeliveryChanged: (_) {},
        isSubmitting: false,
      ),
    );

    final text = tester.widget<Text>(find.text('الأسرة توفر خدمة التوصيل'));
    _expectListTileTitleStyle(text.style, FontWeight.w600);
  });
}

void _noop() {}
