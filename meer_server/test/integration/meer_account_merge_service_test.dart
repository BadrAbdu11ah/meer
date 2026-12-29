import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/services/meer_account_merge_service.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given Meer account merge service', (sessionBuilder, _) {
    test(
      'when the secondary account is a seller then primary personal data '
      'is preserved and seller data and products are transferred',
      () async {
        final session = sessionBuilder.build();
        final now = DateTime.now().toUtc();

        final primaryUser = await const AuthUsers().create(session);
        final secondaryUser = await const AuthUsers().create(session);

        final primaryProfile = await MeerUserProfile.db.insertRow(
          session,
          MeerUserProfile(
            authUserId: primaryUser.id,
            fullName: 'الاسم الأساسي',
            phone: '',
            email: 'primary@example.com',
            role: 'customer',
            isSeller: false,
            address: 'عنوان الحساب الأساسي',
            latitude: 24.5,
            longitude: 39.6,
            createdAt: now,
          ),
        );

        final secondaryProfile = await MeerUserProfile.db.insertRow(
          session,
          MeerUserProfile(
            authUserId: secondaryUser.id,
            fullName: 'اسم حساب الهاتف',
            phone: '966500000701',
            email: 'secondary@example.com',
            role: 'seller',
            isSeller: true,
            address: 'عنوان الحساب الثانوي',
            storeName: 'متجر الأسرة',
            storeDescription: 'وصف المتجر',
            storeAddress: 'عنوان الاستلام',
            storeCity: MeerCity.madinah,
            storeDistrict: 'حي الاختبار',
            storeLatitude: 24.4,
            storeLongitude: 39.7,
            offersDelivery: true,
            deliveryFee: 12,
            createdAt: now,
          ),
        );

        final product = await Product.db.insertRow(
          session,
          Product(
            sellerId: secondaryProfile.id!,
            name: 'منتج الأسرة',
            description: 'منتج تجريبي',
            price: 30,
            isAvailable: true,
            createdAt: now,
          ),
        );

        // هوية الهاتف الموثقة تنتقل مع الدمج؛ رقم الملف وحده
        // لا يكفي بموجب قاعدة PhoneAuthAccount كمصدر وحيد.
        await PhoneAuthAccount.db.insertRow(
          session,
          PhoneAuthAccount(
            authUserId: secondaryUser.id,
            phone: '966500000701',
            createdAt: now,
          ),
        );

        await session.db.transaction((transaction) async {
          await MeerAccountMergeService().mergeProfileAndProducts(
            session,
            userToKeepId: primaryUser.id,
            userToRemoveId: secondaryUser.id,
            transaction: transaction,
          );
        });

        final storedPrimary = await MeerUserProfile.db.findById(
          session,
          primaryProfile.id!,
        );

        expect(storedPrimary, isNotNull);

        // بيانات الحساب الأساسي الشخصية تبقى كما هي.
        expect(storedPrimary!.fullName, 'الاسم الأساسي');
        expect(storedPrimary.address, 'عنوان الحساب الأساسي');
        expect(storedPrimary.latitude, 24.5);
        expect(storedPrimary.longitude, 39.6);
        expect(storedPrimary.email, 'primary@example.com');

        // رقم الهاتف وبيانات المتجر تنتقل إلى الأساسي.
        expect(storedPrimary.phone, '966500000701');
        expect(storedPrimary.isSeller, isTrue);
        expect(storedPrimary.role, 'seller');
        expect(storedPrimary.storeName, 'متجر الأسرة');
        expect(storedPrimary.storeDescription, 'وصف المتجر');
        expect(storedPrimary.storeAddress, 'عنوان الاستلام');
        expect(storedPrimary.storeCity, MeerCity.madinah);
        expect(storedPrimary.storeDistrict, 'حي الاختبار');
        expect(storedPrimary.storeLatitude, 24.4);
        expect(storedPrimary.storeLongitude, 39.7);
        expect(storedPrimary.offersDelivery, isTrue);
        expect(storedPrimary.deliveryFee, 12);

        // المنتج يبقى موجودًا، لكن مالكه يصبح الحساب الأساسي.
        final storedProduct = await Product.db.findById(
          session,
          product.id!,
        );

        expect(storedProduct, isNotNull);
        expect(storedProduct!.sellerId, primaryProfile.id);

        // لم نحذف الملف الثانوي في هذه المرحلة.
        final storedSecondary = await MeerUserProfile.db.findById(
          session,
          secondaryProfile.id!,
        );

        expect(storedSecondary, isNotNull);
        expect(storedSecondary!.authUserId, secondaryUser.id);
      },
    );

    test(
      'when the secondary profile has a phone but no PhoneAuthAccount '
      'identity then the merge is rejected as inconsistent data',
      () async {
        final session = sessionBuilder.build();
        final now = DateTime.now().toUtc();

        final primaryUser = await const AuthUsers().create(session);
        final secondaryUser = await const AuthUsers().create(session);

        await MeerUserProfile.db.insertRow(
          session,
          MeerUserProfile(
            authUserId: primaryUser.id,
            fullName: 'Primary',
            phone: '',
            role: 'customer',
            isSeller: false,
            createdAt: now,
          ),
        );

        // رقم ملف دون هوية هاتف موثقة: ادعاء لا يمكن إثباته.
        await MeerUserProfile.db.insertRow(
          session,
          MeerUserProfile(
            authUserId: secondaryUser.id,
            fullName: 'Secondary',
            phone: '966500000703',
            role: 'customer',
            isSeller: false,
            createdAt: now,
          ),
        );

        await expectLater(
          session.db.transaction((transaction) async {
            await MeerAccountMergeService().mergeProfileAndProducts(
              session,
              userToKeepId: primaryUser.id,
              userToRemoveId: secondaryUser.id,
              transaction: transaction,
            );
          }),
          throwsA(
            isA<MeerException>().having(
              (error) => error.code,
              'code',
              'ACCOUNT_MERGE_PHONE_CONFLICT',
            ),
          ),
        );

        // لم ينتقل أي رقم إلى الملف الأساسي.
        final storedPrimary = await MeerUserProfile.db.findFirstRow(
          session,
          where: (t) => t.authUserId.equals(primaryUser.id),
        );

        expect(storedPrimary!.phone, '');
      },
    );

    test(
      'when merging favorites and discarding the secondary cart '
      'then favorites are deduplicated and the primary cart is preserved',
      () async {
        final session = sessionBuilder.build();
        final now = DateTime.now().toUtc();

        final primaryUser = await const AuthUsers().create(session);
        final secondaryUser = await const AuthUsers().create(session);

        final primaryProfile = await MeerUserProfile.db.insertRow(
          session,
          MeerUserProfile(
            authUserId: primaryUser.id,
            fullName: 'Primary User',
            phone: '',
            email: 'primary-cart@example.com',
            role: 'customer',
            isSeller: false,
            createdAt: now,
          ),
        );

        final secondaryProfile = await MeerUserProfile.db.insertRow(
          session,
          MeerUserProfile(
            authUserId: secondaryUser.id,
            fullName: 'Secondary User',
            phone: '966500000702',
            email: 'secondary-cart@example.com',
            role: 'customer',
            isSeller: false,
            createdAt: now,
          ),
        );

        Future<Product> createProduct(String name) {
          return Product.db.insertRow(
            session,
            Product(
              sellerId: primaryProfile.id!,
              name: name,
              description: 'Merge test product',
              price: 20,
              isAvailable: true,
              createdAt: now,
            ),
          );
        }

        final duplicatedFavoriteProduct = await createProduct(
          'Duplicated favorite',
        );

        final secondaryOnlyFavoriteProduct = await createProduct(
          'Secondary only favorite',
        );

        final cartProduct = await createProduct('Cart product');

        // الحساب الأساسي لديه المفضلة الأولى.
        final primaryFavorite = await FavoriteProduct.db.insertRow(
          session,
          FavoriteProduct(
            userId: primaryProfile.id!,
            productId: duplicatedFavoriteProduct.id!,
            createdAt: now,
          ),
        );

        // الحساب الثانوي لديه المفضلة نفسها ومفضلة إضافية.
        await FavoriteProduct.db.insertRow(
          session,
          FavoriteProduct(
            userId: secondaryProfile.id!,
            productId: duplicatedFavoriteProduct.id!,
            createdAt: now,
          ),
        );

        await FavoriteProduct.db.insertRow(
          session,
          FavoriteProduct(
            userId: secondaryProfile.id!,
            productId: secondaryOnlyFavoriteProduct.id!,
            createdAt: now,
          ),
        );

        // الحساب الأساسي لديه كمية 3.
        final primaryCartItem = await CartItemRecord.db.insertRow(
          session,
          CartItemRecord(
            userId: primaryProfile.id!,
            productId: cartProduct.id!,
            quantity: 3,
            createdAt: now,
            updatedAt: now,
          ),
        );

        // الحساب الثانوي لديه المنتج نفسه بكمية مختلفة.
        await CartItemRecord.db.insertRow(
          session,
          CartItemRecord(
            userId: secondaryProfile.id!,
            productId: cartProduct.id!,
            quantity: 9,
            createdAt: now,
            updatedAt: now,
          ),
        );

        await session.db.transaction((transaction) async {
          await MeerAccountMergeService().mergeFavoritesAndDiscardSecondaryCart(
            session,
            userToKeepId: primaryUser.id,
            userToRemoveId: secondaryUser.id,
            transaction: transaction,
          );
        });

        // المفضلة الأساسية تحتفظ بالمنتج المكرر.
        // والمفضلة الإضافية تنتقل من الحساب الثانوي.
        final primaryFavorites = await FavoriteProduct.db.find(
          session,
          where: (t) => t.userId.equals(primaryProfile.id!),
        );

        expect(primaryFavorites, hasLength(2));

        expect(
          primaryFavorites.map((favorite) => favorite.productId).toSet(),
          {
            duplicatedFavoriteProduct.id,
            secondaryOnlyFavoriteProduct.id,
          },
        );

        expect(
          primaryFavorites.map((favorite) => favorite.id).toSet(),
          contains(primaryFavorite.id),
        );

        // لا تبقى أي مفضلة للحساب الثانوي.
        final secondaryFavorites = await FavoriteProduct.db.find(
          session,
          where: (t) => t.userId.equals(secondaryProfile.id!),
        );

        expect(secondaryFavorites, isEmpty);

        // سلة الحساب الأساسي لم تتغير.
        final primaryCartItems = await CartItemRecord.db.find(
          session,
          where: (t) => t.userId.equals(primaryProfile.id!),
        );

        expect(primaryCartItems, hasLength(1));
        expect(primaryCartItems.single.id, primaryCartItem.id);
        expect(primaryCartItems.single.productId, cartProduct.id);
        expect(primaryCartItems.single.quantity, 3);

        // سلة الحساب الثانوي حُذفت بالكامل.
        final secondaryCartItems = await CartItemRecord.db.find(
          session,
          where: (t) => t.userId.equals(secondaryProfile.id!),
        );

        expect(secondaryCartItems, isEmpty);
      },
    );
  });
}
