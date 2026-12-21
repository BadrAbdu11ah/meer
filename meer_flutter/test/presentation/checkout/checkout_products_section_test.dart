import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/theme/app_theme.dart';
import 'package:meer_flutter/presentation/cart/models/cart_item.dart';
import 'package:meer_flutter/presentation/checkout/view/widgets/checkout_products_section.dart';

void main() {
  testWidgets(
    'ListTile trailing total resolves labelSmall metrics under the M3 theme',
    (tester) async {
      final item = CartItem(
        product: Product(
          id: 1,
          sellerId: 2,
          name: 'منتج تجريبي',
          price: 25,
          isAvailable: true,
          createdAt: DateTime.utc(2026, 1, 1),
        ),
        sellerName: 'أسرة تجريبية',
        quantity: 2,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(Brightness.light),
          home: Scaffold(
            body: CheckoutProductsSection(items: [item]),
          ),
        ),
      );

      // The trailing CurrencyAmount renders '${price * qty} ' = '50.00 '.
      final text = tester.widget<Text>(find.text('50.00 '));
      final style = text.style!;

      // ListTile leading/trailing text uses labelSmall metrics in M3
      // (fontSize 11, letterSpacing 0.5, height 1.45). A bodyMedium base
      // would resolve to fontSize 14 / letterSpacing 0.25 / height 1.43.
      expect(style.fontFamily, AppTheme.fontFamily);
      expect(style.fontSize, 11);
      expect(style.fontWeight, FontWeight.bold);
      expect(style.letterSpacing, 0.5);
      expect(style.height, 1.45);
      expect(style.color, AppTheme.brandRed);
    },
  );
}
