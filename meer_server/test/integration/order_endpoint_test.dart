import 'package:meer_server/src/generated/protocol.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

const _pickupAddress = 'حي الاختبار، المدينة المنورة';

Matcher throwsMeerException(String code) =>
    throwsA(isA<MeerException>().having((error) => error.code, 'code', code));

Future<MeerException> captureMeerException(
  Future<Object?> Function() call,
) async {
  try {
    await call();
  } on MeerException catch (error) {
    return error;
  }
  throw StateError('Expected a MeerException.');
}

void main() {
  withServerpod('Given orders between a customer and a family', (
    sessionBuilder,
    endpoints,
  ) {
    late TestSessionBuilder customerSession;
    late TestSessionBuilder sellerSession;
    late MeerUserProfile seller;
    late Product product;

    /// ينشئ مستخدم مصادقة وملفًا للتطبيق، ويرجع الملف وجلسته.
    Future<(MeerUserProfile, TestSessionBuilder)> createUser({
      required String phone,
      bool isSeller = false,
      bool offersDelivery = false,
      double deliveryFee = 0,
    }) async {
      final session = sessionBuilder.build();

      final authUser = await const AuthUsers().create(session);

      final profile = await MeerUserProfile.db.insertRow(
        session,
        MeerUserProfile(
          authUserId: authUser.id,
          fullName: 'مستخدم تجريبي',
          phone: phone,
          role: isSeller ? 'seller' : 'customer',
          isSeller: isSeller,
          storeName: isSeller ? 'أسرة الاختبار' : null,
          storeAddress: isSeller ? _pickupAddress : null,
          storeCity: isSeller ? MeerCity.madinah : null,
          offersDelivery: offersDelivery,
          deliveryFee: deliveryFee,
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

    Future<void> createSellerWithProduct({
      required bool offersDelivery,
      double deliveryFee = 0,
    }) async {
      final created = await createUser(
        phone: '966500000001',
        isSeller: true,
        offersDelivery: offersDelivery,
        deliveryFee: deliveryFee,
      );

      seller = created.$1;
      sellerSession = created.$2;

      product = await Product.db.insertRow(
        sessionBuilder.build(),
        Product(
          sellerId: seller.id!,
          name: 'كبسة',
          price: 40,
          isAvailable: true,
          createdAt: DateTime.now().toUtc(),
        ),
      );
    }

    Future<OrderInfo> createOrder({
      required String method,
      TestSessionBuilder? buyerSession,
      int quantity = 2,
    }) {
      return endpoints.order.createOrder(
        buyerSession ?? customerSession,
        [OrderItemRequest(productId: product.id!, quantity: quantity)],
        method == 'delivery' ? 'حي الاختبار، شارع 1' : null,
        null,
        null,
        method,
      );
    }

    group('and a family that offers delivery with a fee', () {
      setUp(() async {
        await createSellerWithProduct(offersDelivery: true, deliveryFee: 10);

        final customer = await createUser(phone: '966500000002');
        customerSession = customer.$2;
      });

      test(
        'when creating a delivery order then the server adds the fee to the total',
        () async {
          final order = await createOrder(method: 'delivery');

          expect(order.fulfillmentMethod, 'delivery');
          expect(order.productsSubtotal, 80);
          expect(order.deliveryFee, 10);
          expect(order.totalAmount, 90);
          expect(order.deliveryAddress, isNotNull);
        },
      );

      test(
        'when creating a delivery order then the commission base excludes the fee',
        () async {
          final order = await createOrder(method: 'delivery');

          expect(order.commissionBaseAmount, 80);
        },
      );

      test(
        'when creating a pickup order then there is no fee and no pickup address yet',
        () async {
          final order = await createOrder(method: 'pickup');

          expect(order.fulfillmentMethod, 'pickup');
          expect(order.deliveryFee, 0);
          expect(order.totalAmount, order.productsSubtotal);
          expect(order.deliveryAddress, isNull);
          expect(order.pickupAddress, isNull);
        },
      );

      test(
        'when the family accepts a pickup order then its address is copied to the order',
        () async {
          final order = await createOrder(method: 'pickup');

          final accepted = await endpoints.order.acceptMyOrder(
            sellerSession,
            order.id!,
          );

          expect(accepted, isTrue);

          final updated = await OrderInfo.db.findById(
            sessionBuilder.build(),
            order.id!,
          );

          expect(updated!.status, 'preparing');
          expect(updated.pickupAddress, _pickupAddress);
        },
      );

      test(
        'when the family rejects a pickup order then its address is never exposed',
        () async {
          final order = await createOrder(method: 'pickup');

          await endpoints.order.rejectMyOrder(sellerSession, order.id!);

          final updated = await OrderInfo.db.findById(
            sessionBuilder.build(),
            order.id!,
          );

          expect(updated!.status, 'cancelled');
          expect(updated.pickupAddress, isNull);
        },
      );

      test(
        'when a delivery order has no address then it is rejected',
        () async {
          await expectLater(
            endpoints.order.createOrder(
              customerSession,
              [OrderItemRequest(productId: product.id!, quantity: 1)],
              null,
              null,
              null,
              'delivery',
            ),
            throwsMeerException('ORDER_DELIVERY_ADDRESS_REQUIRED'),
          );
        },
      );

      test(
        'when the family orders from its own store then it is rejected',
        () async {
          await expectLater(
            createOrder(method: 'pickup', buyerSession: sellerSession),
            throwsMeerException('ORDER_OWN_STORE'),
          );
        },
      );

      test(
        'when the fulfillment method is unknown then it is rejected',
        () async {
          await expectLater(
            createOrder(method: 'drone'),
            throwsMeerException('ORDER_INVALID_FULFILLMENT_METHOD'),
          );
        },
      );
    });

    group('and a family that does not offer delivery', () {
      setUp(() async {
        await createSellerWithProduct(offersDelivery: false);

        final customer = await createUser(phone: '966500000002');
        customerSession = customer.$2;
      });

      test('when creating a delivery order then it is rejected', () async {
        await expectLater(
          createOrder(method: 'delivery'),
          throwsMeerException('ORDER_DELIVERY_UNAVAILABLE'),
        );
      });

      test('when creating a pickup order then it succeeds', () async {
        final order = await createOrder(method: 'pickup');

        expect(order.status, 'pending');
      });

      test(
        'when creating an order with an unavailable product then it returns a user-facing error',
        () async {
          product.isAvailable = false;
          await Product.db.updateRow(sessionBuilder.build(), product);

          await expectLater(
            createOrder(method: 'pickup'),
            throwsMeerException('ORDER_PRODUCT_UNAVAILABLE'),
          );
        },
      );

      test(
        'when a seller tries to skip an order state then it returns a user-facing error',
        () async {
          final order = await createOrder(method: 'pickup');

          await expectLater(
            endpoints.order.markMyOrderReady(sellerSession, order.id!),
            throwsMeerException('ORDER_INVALID_TRANSITION'),
          );
        },
      );

      test(
        'when an order is missing or belongs to someone else then it returns the same not-found error',
        () async {
          final order = await createOrder(method: 'pickup');

          final missingQueryError = await captureMeerException(
            () => endpoints.order.getMyOrderDetails(
              customerSession,
              2147483647,
              false,
            ),
          );
          final unauthorizedQueryError = await captureMeerException(
            () => endpoints.order.getMyOrderDetails(
              sellerSession,
              order.id!,
              false,
            ),
          );
          expect(missingQueryError.code, 'ORDER_NOT_FOUND');
          expect(unauthorizedQueryError.code, 'ORDER_NOT_FOUND');
          expect(unauthorizedQueryError.message, missingQueryError.message);
          await expectLater(
            endpoints.order.getMyOrderDetails(customerSession, order.id!, true),
            throwsMeerException('SELLER_PERMISSION_REQUIRED'),
          );

          final missingStatusError = await captureMeerException(
            () => endpoints.order.cancelMyOrder(customerSession, 2147483647),
          );
          final unauthorizedStatusError = await captureMeerException(
            () => endpoints.order.cancelMyOrder(sellerSession, order.id!),
          );
          expect(missingStatusError.code, 'ORDER_NOT_FOUND');
          expect(unauthorizedStatusError.code, 'ORDER_NOT_FOUND');
          expect(unauthorizedStatusError.message, missingStatusError.message);
        },
      );
    });

    group('and a family setting its delivery fee', () {
      setUp(() async {
        await createSellerWithProduct(offersDelivery: true, deliveryFee: 10);
      });

      test('when the fee is above the maximum then it is rejected', () async {
        await expectLater(
          endpoints.seller.activateSeller(
            sellerSession,
            'أسرة الاختبار',
            null,
            _pickupAddress,
            MeerCity.madinah,
            null,
            24.5,
            39.6,
            true,
            501,
          ),
          throwsMeerException('SELLER_DELIVERY_FEE_INVALID'),
        );
      });

      test('when the fee is negative then it is rejected', () async {
        await expectLater(
          endpoints.seller.activateSeller(
            sellerSession,
            'أسرة الاختبار',
            null,
            _pickupAddress,
            MeerCity.madinah,
            null,
            24.5,
            39.6,
            true,
            -1,
          ),
          throwsMeerException('SELLER_DELIVERY_FEE_INVALID'),
        );
      });

      test('when the fee is valid then it is saved', () async {
        final profile = await endpoints.seller.activateSeller(
          sellerSession,
          'أسرة الاختبار',
          null,
          _pickupAddress,
          MeerCity.madinah,
          null,
          24.5,
          39.6,
          true,
          15,
        );

        expect(profile.deliveryFee, 15);
        expect(profile.offersDelivery, isTrue);
      });
    });

    group('and a user without a verified phone', () {
      late TestSessionBuilder unverifiedSession;

      setUp(() async {
        final created = await createUser(phone: '');
        unverifiedSession = created.$2;
      });

      test('when activating selling then it is rejected and the profile stays '
          'a non-seller', () async {
        await expectLater(
          endpoints.seller.activateSeller(
            unverifiedSession,
            'أسرة الاختبار',
            null,
            _pickupAddress,
            MeerCity.madinah,
            null,
            24.5,
            39.6,
            false,
            0,
          ),
          throwsMeerException('SELLER_PHONE_NOT_VERIFIED'),
        );

        final profile = await endpoints.seller.getMyProfile(unverifiedSession);

        expect(profile.isSeller, isFalse);
      });
    });

    group('and a Google-only customer without a verified phone', () {
      late TestSessionBuilder googleSession;
      late MeerUserProfile googleCustomer;

      /// ينشئ حساب Google مرتبطًا بمستخدم مصادقة وملف مِيْر برقم هاتف فارغ.
      Future<MeerUserProfile> createGoogleOnlyCustomer() async {
        final session = sessionBuilder.build();
        final authUser = await const AuthUsers().create(session);

        await GoogleAccount.db.insertRow(
          session,
          GoogleAccount(
            authUserId: authUser.id,
            email: 'google-only@example.com',
            userIdentifier: 'google-sub-google-only',
          ),
        );

        return MeerUserProfile.db.insertRow(
          session,
          MeerUserProfile(
            authUserId: authUser.id,
            fullName: 'عميل Google',
            phone: '',
            role: 'customer',
            isSeller: false,
            createdAt: DateTime.now().toUtc(),
          ),
        );
      }

      setUp(() async {
        await createSellerWithProduct(offersDelivery: false);
        googleCustomer = await createGoogleOnlyCustomer();

        // جهاز مسجل للبائع حتى يُنتج الطلب الناجح سجل إشعار فعليًا.
        await UserDeviceInstallation.db.insertRow(
          sessionBuilder.build(),
          UserDeviceInstallation(
            authUserId: seller.authUserId!,
            installationId: 'seller-phone',
            platform: 'android',
          ),
        );

        googleSession = sessionBuilder.copyWith(
          authentication: AuthenticationOverride.authenticationInfo(
            googleCustomer.authUserId!.toString(),
            {},
          ),
        );
      });

      test('when creating an order then it is rejected and no order data is '
          'stored', () async {
        final session = sessionBuilder.build();
        final authUserId = googleCustomer.authUserId!;

        // شروط مسبقة: حساب Google صالح موجود ورقم الهاتف ما زال فارغًا.
        final googleAccount = await GoogleAccount.db.findFirstRow(
          session,
          where: (t) => t.authUserId.equals(authUserId),
        );
        expect(googleAccount, isNotNull);
        expect(googleCustomer.phone, '');

        await expectLater(
          endpoints.order.createOrder(
            googleSession,
            [OrderItemRequest(productId: product.id!, quantity: 1)],
            null,
            null,
            null,
            'pickup',
          ),
          throwsMeerException('ORDER_PHONE_NOT_VERIFIED'),
        );

        expect(await OrderInfo.db.count(session), 0);
        expect(await OrderItem.db.count(session), 0);
        expect(await OrderConversation.db.count(session), 0);
        expect(await NotificationOutbox.db.count(session), 0);
      });

      test('when the customer has a verified phone then the same account can '
          'create an order', () async {
        // نحاكي الحالة التي يعتمد عليها إنشاء الطلب: وجود رقم موثق في ملف مِيْر.
        googleCustomer.phone = '966500000099';
        await MeerUserProfile.db.updateRow(
          sessionBuilder.build(),
          googleCustomer,
        );

        final order = await endpoints.order.createOrder(
          googleSession,
          [OrderItemRequest(productId: product.id!, quantity: 1)],
          null,
          null,
          null,
          'pickup',
        );

        expect(order.status, 'pending');
        expect(order.customerId, googleCustomer.id);
        expect(await NotificationOutbox.db.count(sessionBuilder.build()), 1);
      });
    });
  });
}
