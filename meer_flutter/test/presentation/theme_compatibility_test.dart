import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/auth/login/components/phone_field.dart';
import 'package:meer_flutter/presentation/auth/verify_otp/view/verify_otp_view.dart';
import 'package:meer_flutter/presentation/cart/models/cart_item.dart';
import 'package:meer_flutter/presentation/cart/view/widgets/cart_item_card.dart';
import 'package:meer_flutter/presentation/customer_orders/view/widgets/order_item_tile.dart';
import 'package:meer_flutter/presentation/product_details/view/widgets/products_details_image.dart';
import 'package:meer_flutter/presentation/product_form/view/product_form_view.dart';
import 'package:meer_flutter/presentation/seller_orders/view/widgets/seller_order_empty.dart';
import 'package:meer_flutter/presentation/seller_products/view/widgets/seller_product_card.dart';
import 'package:meer_flutter/presentation/seller_products/view/widgets/seller_product_image.dart';
import 'package:meer_flutter/presentation/shared/widgets/app_image_placeholder.dart';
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

  Product product({String? imageUrl}) {
    return Product(
      id: 1,
      sellerId: 2,
      name: 'منتج تجريبي',
      price: 10,
      imageUrl: imageUrl,
      isAvailable: true,
      createdAt: DateTime.utc(2026, 1, 1),
    );
  }

  ColorScheme colorsFor(Brightness brightness) =>
      brightness == Brightness.dark ? darkColors : lightColors;

  Widget themed(Widget child, Brightness brightness) {
    return MaterialApp(
      theme: ThemeData(colorScheme: colorsFor(brightness)),
      home: Scaffold(body: child),
    );
  }

  void expectImagePlaceholderColors(
    WidgetTester tester,
    Finder ancestor,
    ColorScheme colors,
  ) {
    final placeholder = find.descendant(
      of: ancestor,
      matching: find.byType(AppImagePlaceholder),
    );
    expect(placeholder, findsOneWidget);

    final box = tester.widget<ColoredBox>(
      find.descendant(of: placeholder, matching: find.byType(ColoredBox)),
    );
    expect(box.color, colors.surfaceContainerHighest);

    final icon = tester.widget<Icon>(
      find.descendant(of: placeholder, matching: find.byType(Icon)),
    );
    expect(icon.color, colors.onSurfaceVariant);
  }

  for (final brightness in Brightness.values) {
    final colors = colorsFor(brightness);

    testWidgets('product image placeholder follows $brightness theme', (
      tester,
    ) async {
      await tester.pumpWidget(
        themed(
          const SizedBox(
            height: 120,
            child: ProductCardImage(
              imageUrl: null,
              isFavorite: false,
              onFavoriteTap: null,
            ),
          ),
          brightness,
        ),
      );

      expectImagePlaceholderColors(
        tester,
        find.byType(ProductCardImage),
        colors,
      );
    });

    testWidgets('product details image placeholder follows $brightness theme', (
      tester,
    ) async {
      await tester.pumpWidget(
        themed(const ProductsDetailsImage(imageUrl: null), brightness),
      );

      expectImagePlaceholderColors(
        tester,
        find.byType(ProductsDetailsImage),
        colors,
      );
    });

    testWidgets('cart item image placeholder follows $brightness theme', (
      tester,
    ) async {
      await tester.pumpWidget(
        themed(
          CartItemCard(
            isLoading: false,
            item: CartItem(
              product: product(),
              sellerName: 'أسرة النور',
            ),
            onIncrease: () {},
            onDecrease: () {},
            onRemove: () {},
          ),
          brightness,
        ),
      );

      expectImagePlaceholderColors(
        tester,
        find.byType(CartItemCard),
        colors,
      );
    });

    testWidgets('seller product image placeholder follows $brightness theme', (
      tester,
    ) async {
      await tester.pumpWidget(
        themed(SellerProductImage(product: product()), brightness),
      );

      expectImagePlaceholderColors(
        tester,
        find.byType(SellerProductImage),
        colors,
      );
    });

    testWidgets('product form image placeholder follows $brightness theme', (
      tester,
    ) async {
      await tester.pumpWidget(
        themed(
          ProductFormView(
            isSubmitting: false,
            onSubmit:
                ({
                  required String name,
                  required String price,
                  String? description,
                  String? imageUrl,
                  Uint8List? newImageBytes,
                  String? newImageExtension,
                }) {},
          ),
          brightness,
        ),
      );

      expectImagePlaceholderColors(
        tester,
        find.byType(ProductFormView),
        colors,
      );
    });

    testWidgets(
      'seller order empty icon uses onSurfaceVariant in $brightness',
      (
        tester,
      ) async {
        await tester.pumpWidget(themed(const SellerOrderEmpty(), brightness));

        final icon = tester.widget<Icon>(
          find.byIcon(Icons.inbox_outlined),
        );
        expect(icon.color, colors.onSurfaceVariant);
      },
    );

    testWidgets('order item tile icon uses onSurfaceVariant in $brightness', (
      tester,
    ) async {
      await tester.pumpWidget(
        themed(
          OrderItemTile(
            item: OrderItem(
              orderId: 1,
              productId: 2,
              quantity: 1,
              price: 5,
            ),
          ),
          brightness,
        ),
      );

      final icon = tester.widget<Icon>(
        find.byIcon(Icons.restaurant_outlined),
      );
      expect(icon.color, colors.onSurfaceVariant);
    });

    testWidgets('seller product delete icon uses error color in $brightness', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(colorScheme: colors),
          home: Scaffold(
            body: Builder(
              builder: (context) => SellerProductCard(
                product: product(),
                theme: Theme.of(context),
                colors: colors,
                isUpdating: false,
                onAvailabilityChanged: (_, _) {},
                onEdit: (_) {},
                onDeleteRequested: (_) {},
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();

      final icon = tester.widget<Icon>(find.byIcon(Icons.delete_outline));
      expect(icon.color, colors.error);
    });

    testWidgets('phone field hint uses onSurfaceVariant in $brightness', (
      tester,
    ) async {
      await tester.pumpWidget(
        themed(
          PhoneField(
            invalidMessage: 'رقم غير صالح',
            focusNode: FocusNode(),
            controller: TextEditingController(),
          ),
          brightness,
        ),
      );

      final field = tester.widget<IntlPhoneField>(
        find.byType(IntlPhoneField),
      );
      expect(field.decoration.hintStyle?.color, colors.onSurfaceVariant);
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
      expect(pinTheme.textStyle?.fontFamily, 'Cairo');

      // The screen applies the shared AppPinThemes configuration for every
      // pin state, not just the default theme.
      final focusedBorder =
          pinInput.focusedPinTheme!.decoration!.border! as Border;
      expect(focusedBorder.top.color, colors.primary);
      expect(focusedBorder.top.width, 2);

      final submitted = pinInput.submittedPinTheme!;
      final submittedDecoration = submitted.decoration!;
      expect(
        (submittedDecoration.border! as Border).top.color,
        colors.primary,
      );
      expect(
        submittedDecoration.color,
        colors.primaryContainer.withValues(alpha: 0.15),
      );

      final errorBorder = pinInput.errorPinTheme!.decoration!.border! as Border;
      expect(errorBorder.top.color, colors.error);
      expect(errorBorder.top.width, 2);
    });
  }
}
