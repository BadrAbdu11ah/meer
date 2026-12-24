import 'package:meer_server/src/endpoints/seller_endpoint.dart';
import 'package:meer_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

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
  withServerpod('Given account profile updates', (sessionBuilder, endpoints) {
    /// ينشئ مستخدم مصادقة وملف مِيْر، ويرجع الملف وجلسته.
    Future<(MeerUserProfile, TestSessionBuilder, Session)> createUser({
      String fullName = 'مستخدم تجريبي',
      String phone = '966500000001',
      String? address,
      double? latitude,
      double? longitude,
      bool isSeller = false,
    }) async {
      final session = sessionBuilder.build();

      final authUser = await const AuthUsers().create(session);

      final profile = await MeerUserProfile.db.insertRow(
        session,
        MeerUserProfile(
          authUserId: authUser.id,
          fullName: fullName,
          phone: phone,
          email: 'user@example.com',
          role: isSeller ? 'seller' : 'customer',
          isSeller: isSeller,
          address: address,
          latitude: latitude,
          longitude: longitude,
          storeName: isSeller ? 'أسرة الاختبار' : null,
          storeDescription: isSeller ? 'وصف المتجر' : null,
          storeAddress: isSeller ? 'عنوان الاستلام' : null,
          storeCity: isSeller ? MeerCity.madinah : null,
          storeDistrict: isSeller ? 'حي المتجر' : null,
          storeLatitude: isSeller ? 24.5 : null,
          storeLongitude: isSeller ? 39.6 : null,
          offersDelivery: isSeller,
          deliveryFee: isSeller ? 10 : 0,
          createdAt: DateTime.now().toUtc(),
        ),
      );

      final authenticated = sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          authUser.id.toString(),
          {},
        ),
      );

      return (profile, authenticated, authenticated.build());
    }

    test(
      'when an authenticated user updates the name then it is trimmed and '
      'saved',
      () async {
        final (profile, session, _) = await createUser();

        final updated = await endpoints.seller.updateMyAccountProfile(
          session,
          '  الاسم الجديد  ',
          null,
          null,
          null,
        );

        expect(updated.id, profile.id);
        expect(updated.fullName, 'الاسم الجديد');

        final stored = await MeerUserProfile.db.findById(
          sessionBuilder.build(),
          profile.id!,
        );
        expect(stored!.fullName, 'الاسم الجديد');
      },
    );

    test('when the name is empty or blank then it is rejected', () async {
      final (_, session, _) = await createUser();

      await expectLater(
        endpoints.seller.updateMyAccountProfile(session, '', null, null, null),
        throwsMeerException('FULL_NAME_REQUIRED'),
      );

      await expectLater(
        endpoints.seller.updateMyAccountProfile(
          session,
          '   ',
          null,
          null,
          null,
        ),
        throwsMeerException('FULL_NAME_REQUIRED'),
      );
    });

    test(
      'when address and coordinates are provided then they are saved',
      () async {
        final (_, session, _) = await createUser();

        final updated = await endpoints.seller.updateMyAccountProfile(
          session,
          'مستخدم تجريبي',
          '  حي النرجس، شارع 5  ',
          24.467174,
          39.611156,
        );

        expect(updated.address, 'حي النرجس، شارع 5');
        expect(updated.latitude, 24.467174);
        expect(updated.longitude, 39.611156);
      },
    );

    test(
      'when only a manual address is provided then it is saved without '
      'coordinates',
      () async {
        final (_, session, _) = await createUser(
          address: 'عنوان قديم',
          latitude: 24.0,
          longitude: 39.0,
        );

        final updated = await endpoints.seller.updateMyAccountProfile(
          session,
          'مستخدم تجريبي',
          'عنوان يدوي فقط',
          null,
          null,
        );

        expect(updated.address, 'عنوان يدوي فقط');
        expect(updated.latitude, isNull);
        expect(updated.longitude, isNull);
      },
    );

    test(
      'when address and coordinates are cleared then the personal location '
      'is removed but the name is kept',
      () async {
        final (_, session, _) = await createUser(
          fullName: 'الاسم المحفوظ',
          address: 'عنوان قديم',
          latitude: 24.0,
          longitude: 39.0,
        );

        final updated = await endpoints.seller.updateMyAccountProfile(
          session,
          'الاسم المحفوظ',
          null,
          null,
          null,
        );

        expect(updated.fullName, 'الاسم المحفوظ');
        expect(updated.address, isNull);
        expect(updated.latitude, isNull);
        expect(updated.longitude, isNull);
      },
    );

    test('when only one coordinate is provided then it is rejected', () async {
      final (_, session, _) = await createUser();

      await expectLater(
        endpoints.seller.updateMyAccountProfile(
          session,
          'مستخدم تجريبي',
          null,
          24.0,
          null,
        ),
        throwsMeerException('SELLER_LOCATION_INVALID'),
      );

      await expectLater(
        endpoints.seller.updateMyAccountProfile(
          session,
          'مستخدم تجريبي',
          null,
          null,
          39.0,
        ),
        throwsMeerException('SELLER_LOCATION_INVALID'),
      );
    });

    test('when coordinates are out of range then they are rejected', () async {
      final (_, session, _) = await createUser();

      await expectLater(
        endpoints.seller.updateMyAccountProfile(
          session,
          'مستخدم تجريبي',
          null,
          91,
          39,
        ),
        throwsMeerException('SELLER_LOCATION_INVALID'),
      );

      await expectLater(
        endpoints.seller.updateMyAccountProfile(
          session,
          'مستخدم تجريبي',
          null,
          24,
          181,
        ),
        throwsMeerException('SELLER_LOCATION_INVALID'),
      );
    });

    test('when coordinates are not finite then they are rejected', () async {
      final (_, _, directSession) = await createUser();
      final endpoint = SellerEndpoint();

      // قيم NaN/Infinity لا يمكن إرسالها عبر تسلسل JSON، لذا نستدعي
      // العملية مباشرة للتحقق من دفاع الخادم.
      await expectLater(
        endpoint.updateMyAccountProfile(
          directSession,
          'مستخدم تجريبي',
          null,
          double.nan,
          39,
        ),
        throwsMeerException('SELLER_LOCATION_INVALID'),
      );

      await expectLater(
        endpoint.updateMyAccountProfile(
          directSession,
          'مستخدم تجريبي',
          null,
          24,
          double.infinity,
        ),
        throwsMeerException('SELLER_LOCATION_INVALID'),
      );
    });

    test('when the caller is not authenticated then it is rejected', () async {
      // نقطة النهاية تتطلب تسجيل الدخول فيرفضها الإرسال قبل الوصول
      // إلى المنطق.
      await expectLater(
        endpoints.seller.updateMyAccountProfile(
          sessionBuilder,
          'مستخدم تجريبي',
          null,
          null,
          null,
        ),
        throwsA(isA<ServerpodUnauthenticatedException>()),
      );

      // والدفاع الثاني داخل العملية يرفض الجلسة غير المصادقة أيضًا.
      await expectLater(
        SellerEndpoint().updateMyAccountProfile(
          sessionBuilder.build(),
          'مستخدم تجريبي',
          null,
          null,
          null,
        ),
        throwsMeerException('AUTHENTICATION_REQUIRED'),
      );
    });

    test(
      'when a seller updates personal info then phone, email, role, '
      'isSeller, store fields and delivery settings are unchanged',
      () async {
        final (profile, session, _) = await createUser(
          fullName: 'اسم البائع',
          isSeller: true,
        );

        final updated = await endpoints.seller.updateMyAccountProfile(
          session,
          'اسم البائع الجديد',
          'عنوان التوصيل الشخصي',
          21.4,
          39.8,
        );

        expect(updated.fullName, 'اسم البائع الجديد');
        expect(updated.address, 'عنوان التوصيل الشخصي');
        expect(updated.latitude, 21.4);
        expect(updated.longitude, 39.8);

        // بيانات الحساب والمصادقة لم تتغير.
        expect(updated.authUserId, profile.authUserId);
        expect(updated.phone, profile.phone);
        expect(updated.email, profile.email);
        expect(updated.role, profile.role);
        expect(updated.isSeller, isTrue);

        // حقول المتجر وإعدادات التوصيل لم تتغير.
        expect(updated.storeName, profile.storeName);
        expect(updated.storeDescription, profile.storeDescription);
        expect(updated.storeAddress, profile.storeAddress);
        expect(updated.storeCity, profile.storeCity);
        expect(updated.storeDistrict, profile.storeDistrict);
        expect(updated.storeLatitude, profile.storeLatitude);
        expect(updated.storeLongitude, profile.storeLongitude);
        expect(updated.offersDelivery, profile.offersDelivery);
        expect(updated.deliveryFee, profile.deliveryFee);
      },
    );

    test(
      'when a customer updates personal info then store fields stay empty '
      'and the AuthUser link is preserved',
      () async {
        final (profile, session, _) = await createUser();

        final updated = await endpoints.seller.updateMyAccountProfile(
          session,
          'اسم العميل الجديد',
          null,
          null,
          null,
        );

        expect(updated.fullName, 'اسم العميل الجديد');
        expect(updated.authUserId, profile.authUserId);
        expect(updated.isSeller, isFalse);
        expect(updated.storeName, isNull);
        expect(updated.storeAddress, isNull);
        expect(updated.storeCity, isNull);
        expect(updated.storeLatitude, isNull);
        expect(updated.storeLongitude, isNull);
      },
    );
  });
}
