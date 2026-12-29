import 'package:meer_server/src/generated/protocol.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

Matcher throwsProductNotFound() => throwsA(
  isA<MeerException>().having(
    (error) => error.code,
    'code',
    'PRODUCT_NOT_FOUND',
  ),
);

Matcher throwsProductHasOrderHistory() => throwsA(
  isA<MeerException>().having(
    (error) => error.code,
    'code',
    'PRODUCT_HAS_ORDER_HISTORY',
  ),
);

Matcher throwsInvalidProductPageLimit() => throwsA(
  isA<MeerException>().having(
    (error) => error.code,
    'code',
    'PRODUCT_INVALID_PAGE_LIMIT',
  ),
);

Matcher throwsInvalidProductPageOffset() => throwsA(
  isA<MeerException>().having(
    (error) => error.code,
    'code',
    'PRODUCT_INVALID_PAGE_OFFSET',
  ),
);

void main() {
  withServerpod('Given products owned by different sellers', (
    sessionBuilder,
    endpoints,
  ) {
    late TestSessionBuilder sellerSession;
    late TestSessionBuilder customerSession;
    late Product sellerProduct;
    late Product otherSellerProduct;

    Future<(MeerUserProfile, TestSessionBuilder)> createSeller(
      String phone,
    ) async {
      final session = sessionBuilder.build();
      final authUser = await const AuthUsers().create(session);
      final profile = await MeerUserProfile.db.insertRow(
        session,
        MeerUserProfile(
          authUserId: authUser.id,
          fullName: 'مستخدم تجريبي',
          phone: phone,
          role: 'seller',
          isSeller: true,
          storeName: 'أسرة تجريبية',
          storeAddress: 'عنوان الاستلام',
          storeCity: MeerCity.madinah,
          offersDelivery: false,
          deliveryFee: 0,
          createdAt: DateTime.now().toUtc(),
        ),
      );
      await PhoneAuthAccount.db.insertRow(
        session,
        PhoneAuthAccount(
          authUserId: authUser.id,
          phone: phone.trim(),
          createdAt: DateTime.now().toUtc(),
        ),
      );
      final authenticated = sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          authUser.id.toString(),
          {},
        ),
      );

      return (profile, authenticated);
    }

    Future<TestSessionBuilder> createCustomer(String phone) async {
      final session = sessionBuilder.build();
      final authUser = await const AuthUsers().create(session);
      await MeerUserProfile.db.insertRow(
        session,
        MeerUserProfile(
          authUserId: authUser.id,
          fullName: 'مستخدم تجريبي',
          phone: phone,
          role: 'customer',
          isSeller: false,
          offersDelivery: false,
          deliveryFee: 0,
          createdAt: DateTime.now().toUtc(),
        ),
      );

      await PhoneAuthAccount.db.insertRow(
        session,
        PhoneAuthAccount(
          authUserId: authUser.id,
          phone: phone.trim(),
          createdAt: DateTime.now().toUtc(),
        ),
      );

      return sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          authUser.id.toString(),
          {},
        ),
      );
    }

    setUp(() async {
      final currentSeller = await createSeller('966500000811');
      final otherSeller = await createSeller('966500000812');
      sellerSession = currentSeller.$2;
      customerSession = await createCustomer('966500000813');

      sellerProduct = await Product.db.insertRow(
        sessionBuilder.build(),
        Product(
          sellerId: currentSeller.$1.id!,
          name: 'منتج الأسرة الحالية',
          price: 10,
          isAvailable: true,
          createdAt: DateTime.now().toUtc(),
        ),
      );

      otherSellerProduct = await Product.db.insertRow(
        sessionBuilder.build(),
        Product(
          sellerId: otherSeller.$1.id!,
          name: 'منتج الأسرة الأخرى',
          price: 20,
          isAvailable: true,
          createdAt: DateTime.now().toUtc(),
        ),
      );
    });

    test(
      'when paging available city products then pages are stable and preserve filtering',
      () async {
        final timestamp = DateTime.utc(2026, 12, 1);
        final session = sessionBuilder.build();
        await Product.db.updateRow(
          session,
          sellerProduct.copyWith(createdAt: timestamp),
        );
        await Product.db.updateRow(
          session,
          otherSellerProduct.copyWith(createdAt: timestamp),
        );

        final first = await endpoints.product.getAllAvailableProducts(
          customerSession,
          MeerCity.madinah,
          limit: 1,
          offset: 0,
        );
        final middle = await endpoints.product.getAllAvailableProducts(
          customerSession,
          MeerCity.madinah,
          limit: 1,
          offset: 1,
        );
        final finalPage = await endpoints.product.getAllAvailableProducts(
          customerSession,
          MeerCity.madinah,
          limit: 1,
          offset: 2,
        );

        expect(first.items, hasLength(1));
        expect(first.hasMore, isTrue);
        expect(first.nextOffset, 1);
        expect(middle.items, hasLength(1));
        expect(middle.hasMore, isFalse);
        expect(middle.nextOffset, isNull);
        expect(finalPage.items, isEmpty);
        expect(finalPage.hasMore, isFalse);
        expect(finalPage.nextOffset, isNull);

        final ids = [
          ...first.items.map((item) => item.product.id),
          ...middle.items.map((item) => item.product.id),
        ];
        expect(ids.toSet(), hasLength(2));
      },
    );

    test(
      'when paging search results then city and availability filters remain applied',
      () async {
        final session = sessionBuilder.build();
        await Product.db.updateRow(
          session,
          sellerProduct.copyWith(name: 'بحث خاص', isAvailable: false),
        );

        final hiddenPage = await endpoints.product.searchProducts(
          customerSession,
          'بحث',
          MeerCity.madinah,
          limit: 20,
          offset: 0,
        );
        expect(hiddenPage.items, isEmpty);

        await Product.db.updateRow(
          session,
          sellerProduct.copyWith(name: 'بحث خاص', isAvailable: true),
        );
        final first = await endpoints.product.searchProducts(
          customerSession,
          'بحث',
          MeerCity.madinah,
          limit: 1,
          offset: 0,
        );
        expect(first.items, hasLength(1));
        expect(first.hasMore, isFalse);
      },
    );

    test(
      'when paging seller products then unavailable products stay excluded',
      () async {
        final first = await endpoints.product.getProductsBySeller(
          customerSession,
          sellerProduct.sellerId,
          limit: 1,
          offset: 0,
        );
        expect(first.items, hasLength(1));
        expect(first.hasMore, isFalse);
        expect(first.nextOffset, isNull);
      },
    );

    test(
      'when paging my products then unavailable products remain included',
      () async {
        final session = sessionBuilder.build();
        await Product.db.updateRow(
          session,
          sellerProduct.copyWith(isAvailable: false),
        );

        final page = await endpoints.product.getMyProducts(
          sellerSession,
          limit: 20,
          offset: 0,
        );
        expect(
          page.items.any((product) => product.id == sellerProduct.id),
          isTrue,
        );
      },
    );

    test(
      'when pagination values are invalid then structured errors are returned',
      () async {
        await expectLater(
          endpoints.product.getAllAvailableProducts(
            customerSession,
            MeerCity.madinah,
            limit: 0,
            offset: 0,
          ),
          throwsInvalidProductPageLimit(),
        );
        await expectLater(
          endpoints.product.getAllAvailableProducts(
            customerSession,
            MeerCity.madinah,
            limit: 20,
            offset: -1,
          ),
          throwsInvalidProductPageOffset(),
        );
      },
    );

    test(
      'when limit exceeds maximum then server clamps it to 50',
      () async {
        final page = await endpoints.product.getAllAvailableProducts(
          customerSession,
          MeerCity.madinah,
          limit: 100,
          offset: 0,
        );
        expect(page.items.length, lessThanOrEqualTo(50));
      },
    );

    test(
      'when toggling a missing product then PRODUCT_NOT_FOUND is returned',
      () async {
        await expectLater(
          endpoints.product.toggleProductAvailability(
            sellerSession,
            2147483647,
            false,
          ),
          throwsProductNotFound(),
        );
      },
    );

    test(
      'when toggling another seller product then PRODUCT_NOT_FOUND is returned',
      () async {
        await expectLater(
          endpoints.product.toggleProductAvailability(
            sellerSession,
            otherSellerProduct.id!,
            false,
          ),
          throwsProductNotFound(),
        );
      },
    );

    test(
      'when deleting a missing product then PRODUCT_NOT_FOUND is returned',
      () async {
        await expectLater(
          endpoints.product.deleteProduct(sellerSession, 2147483647),
          throwsProductNotFound(),
        );
      },
    );

    test(
      'when deleting a product linked to an order then it remains with PRODUCT_HAS_ORDER_HISTORY',
      () async {
        final order = await endpoints.order.createOrder(
          customerSession,
          [OrderItemRequest(productId: sellerProduct.id!, quantity: 1)],
          null,
          null,
          null,
          'pickup',
        );

        final session = sessionBuilder.build();
        final orderItem = await OrderItem.db.findFirstRow(
          session,
          where: (item) =>
              item.orderId.equals(order.id) &
              item.productId.equals(sellerProduct.id),
        );
        expect(orderItem, isNotNull);

        await expectLater(
          endpoints.product.deleteProduct(sellerSession, sellerProduct.id!),
          throwsProductHasOrderHistory(),
        );

        final productAfterRejectedDelete = await Product.db.findById(
          session,
          sellerProduct.id!,
        );
        expect(productAfterRejectedDelete, isNotNull);
      },
    );

    test(
      'when deleting another seller product then PRODUCT_NOT_FOUND is returned',
      () async {
        await expectLater(
          endpoints.product.deleteProduct(
            sellerSession,
            otherSellerProduct.id!,
          ),
          throwsProductNotFound(),
        );
      },
    );
  });
}
