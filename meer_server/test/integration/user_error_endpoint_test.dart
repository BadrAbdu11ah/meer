import 'package:meer_server/src/generated/protocol.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

Matcher throwsMeerException(String code) => throwsA(
  isA<MeerException>().having((error) => error.code, 'code', code),
);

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
  withServerpod('Given user-facing cart and product errors', (
    sessionBuilder,
    endpoints,
  ) {
    late TestSessionBuilder customerSession;
    late TestSessionBuilder sellerSession;
    late MeerUserProfile seller;
    late Product firstSellerProduct;
    late Product secondSellerProduct;

    Future<(MeerUserProfile, TestSessionBuilder)> createProfile({
      required String phone,
      required bool isSeller,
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
          storeName: isSeller ? 'أسرة تجريبية' : null,
          storeAddress: isSeller ? 'عنوان الاستلام' : null,
          storeCity: isSeller ? MeerCity.madinah : null,
          offersDelivery: false,
          deliveryFee: 0,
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

    setUp(() async {
      final firstSeller = await createProfile(
        phone: '966500000801',
        isSeller: true,
      );
      seller = firstSeller.$1;
      sellerSession = firstSeller.$2;

      final secondSeller = await createProfile(
        phone: '966500000802',
        isSeller: true,
      );
      final customer = await createProfile(
        phone: '966500000803',
        isSeller: false,
      );
      customerSession = customer.$2;

      firstSellerProduct = await Product.db.insertRow(
        sessionBuilder.build(),
        Product(
          sellerId: seller.id!,
          name: 'منتج الأسرة الأولى',
          price: 10,
          isAvailable: true,
          createdAt: DateTime.now().toUtc(),
        ),
      );
      secondSellerProduct = await Product.db.insertRow(
        sessionBuilder.build(),
        Product(
          sellerId: secondSeller.$1.id!,
          name: 'منتج الأسرة الثانية',
          price: 20,
          isAvailable: true,
          createdAt: DateTime.now().toUtc(),
        ),
      );
    });

    test(
      'when adding products from different sellers then the cart returns a stable error',
      () async {
        await endpoints.cart.addItem(
          customerSession,
          firstSellerProduct.id!,
          1,
        );

        await expectLater(
          endpoints.cart.addItem(
            customerSession,
            secondSellerProduct.id!,
            1,
          ),
          throwsMeerException('CART_MULTIPLE_SELLERS'),
        );
      },
    );

    test(
      'when a product is missing or belongs to another seller then the endpoint returns the same not-found error',
      () async {
        Future<Product> updateProduct(int productId) {
          return endpoints.product.updateProduct(
            sellerSession,
            Product(
              id: productId,
              sellerId: seller.id!,
              name: 'تعديل تجريبي',
              price: 10,
              isAvailable: true,
              createdAt: DateTime.now().toUtc(),
            ),
          );
        }

        final unauthorizedError = await captureMeerException(
          () => updateProduct(secondSellerProduct.id!),
        );
        final missingError = await captureMeerException(
          () => updateProduct(2147483647),
        );

        expect(unauthorizedError.code, 'PRODUCT_NOT_FOUND');
        expect(missingError.code, 'PRODUCT_NOT_FOUND');
        expect(unauthorizedError.message, 'المنتج غير موجود.');
        expect(unauthorizedError.message, missingError.message);
      },
    );

    test(
      'when requesting an unsupported image type then a stable error is returned',
      () async {
        await expectLater(
          endpoints.image.createProductImageUpload(sellerSession, 'gif'),
          throwsMeerException('IMAGE_INVALID_TYPE'),
        );
      },
    );
  });
}
