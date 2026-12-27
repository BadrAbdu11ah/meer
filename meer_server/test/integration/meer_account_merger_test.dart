import 'dart:typed_data';

import 'package:meer_server/src/auth/meer_account_merge_config.dart';
import 'package:meer_server/src/auth/phone_otp_idp_config.dart';
import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/services/meer_account_merge_service.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:serverpod_auth_idp_server/providers/google.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

class _MergeFixture {
  const _MergeFixture({
    required this.primaryUserId,
    required this.secondaryUserId,
    required this.primaryProfile,
    required this.secondaryProfile,
    required this.phone,
    required this.primaryProduct,
    required this.secondaryOnlyFavoriteProduct,
  });

  final UuidValue primaryUserId;
  final UuidValue secondaryUserId;
  final MeerUserProfile primaryProfile;
  final MeerUserProfile secondaryProfile;
  final String phone;
  final Product primaryProduct;
  final Product secondaryOnlyFavoriteProduct;
}

void main() {
  withServerpod('Given complete Meer account merging', (
    sessionBuilder,
    _,
  ) {
    setUpAll(() {
      AuthServices.set(
        tokenManagerBuilders: [
          JwtConfigFromPasswords(),
        ],
        identityProviderBuilders: [
          PhoneOtpIdpConfig(),
          GoogleIdpConfig(
            clientSecret: GoogleClientSecret.fromJsonString(
              '{"web":{"client_id":"test-client-id",'
              '"client_secret":"test-client-secret",'
              '"redirect_uris":[]}}',
            ),
          ),
        ],
      );
    });

    test(
      'when merging Google primary and phone secondary accounts '
      'then identities and application data are merged and '
      'secondary account records are deleted',
      () async {
        final session = sessionBuilder.build();
        final fixture = await _createMergeFixture(session);

        await AccountMerger(
          config: createMeerAccountMergeConfig(),
        ).merge(
          session,
          userToKeepId: fixture.primaryUserId,
          userToRemoveId: fixture.secondaryUserId,
        );

        // The primary AuthUser remains and the secondary is deleted.
        expect(
          await AuthUser.db.findById(
            session,
            fixture.primaryUserId,
          ),
          isNotNull,
        );

        expect(
          await AuthUser.db.findById(
            session,
            fixture.secondaryUserId,
          ),
          isNull,
        );

        // The primary Google identity remains attached to the primary user.
        final googleAccount = await GoogleAccount.db.findFirstRow(
          session,
          where: (t) => t.userIdentifier.equals('google-sub-merge-primary'),
        );

        expect(googleAccount, isNotNull);
        expect(googleAccount!.authUserId, fixture.primaryUserId);

        // The secondary phone identity moves to the primary user.
        final phoneAccount = await PhoneAuthAccount.db.findFirstRow(
          session,
          where: (t) => t.phone.equals(fixture.phone),
        );

        expect(phoneAccount, isNotNull);
        expect(phoneAccount!.authUserId, fixture.primaryUserId);

        // The primary Meer profile remains.
        final primaryProfile = await MeerUserProfile.db.findById(
          session,
          fixture.primaryProfile.id!,
        );

        expect(primaryProfile, isNotNull);
        expect(primaryProfile!.authUserId, fixture.primaryUserId);

        // Primary personal data is preserved while seller data is transferred.
        expect(primaryProfile.fullName, 'Google Primary');
        expect(primaryProfile.email, 'primary@example.com');
        expect(primaryProfile.phone, fixture.phone);
        expect(primaryProfile.address, 'Primary personal address');
        expect(primaryProfile.isSeller, isTrue);
        expect(primaryProfile.role, 'seller');
        expect(primaryProfile.storeName, 'Secondary Family Store');

        // The secondary Meer profile is removed through the FK cascade.
        expect(
          await MeerUserProfile.db.findById(
            session,
            fixture.secondaryProfile.id!,
          ),
          isNull,
        );

        // Both secondary products now belong to the primary profile.
        final primaryProduct = await Product.db.findById(
          session,
          fixture.primaryProduct.id!,
        );

        final secondaryOnlyFavoriteProduct = await Product.db.findById(
          session,
          fixture.secondaryOnlyFavoriteProduct.id!,
        );

        expect(primaryProduct, isNotNull);
        expect(
          primaryProduct!.sellerId,
          fixture.primaryProfile.id,
        );

        expect(secondaryOnlyFavoriteProduct, isNotNull);
        expect(
          secondaryOnlyFavoriteProduct!.sellerId,
          fixture.primaryProfile.id,
        );

        // Favorites are merged and duplicate favorites are removed.
        final primaryFavorites = await FavoriteProduct.db.find(
          session,
          where: (t) => t.userId.equals(fixture.primaryProfile.id!),
        );

        expect(primaryFavorites, hasLength(2));
        expect(
          primaryFavorites.map((item) => item.productId).toSet(),
          {
            fixture.primaryProduct.id,
            fixture.secondaryOnlyFavoriteProduct.id,
          },
        );

        final secondaryFavorites = await FavoriteProduct.db.find(
          session,
          where: (t) => t.userId.equals(fixture.secondaryProfile.id!),
        );

        expect(secondaryFavorites, isEmpty);

        // The primary cart is preserved without importing the secondary cart.
        final primaryCart = await CartItemRecord.db.find(
          session,
          where: (t) => t.userId.equals(fixture.primaryProfile.id!),
        );

        expect(primaryCart, hasLength(1));
        expect(primaryCart.single.quantity, 3);
        expect(
          primaryCart.single.productId,
          fixture.primaryProduct.id,
        );

        final secondaryCart = await CartItemRecord.db.find(
          session,
          where: (t) => t.userId.equals(fixture.secondaryProfile.id!),
        );

        expect(secondaryCart, isEmpty);

        // Secondary refresh tokens are removed; primary tokens remain.
        final primaryRefreshTokens = await RefreshToken.db.find(
          session,
          where: (t) => t.authUserId.equals(fixture.primaryUserId),
        );

        final secondaryRefreshTokens = await RefreshToken.db.find(
          session,
          where: (t) => t.authUserId.equals(fixture.secondaryUserId),
        );

        expect(primaryRefreshTokens, hasLength(1));
        expect(secondaryRefreshTokens, isEmpty);

        // Secondary server-side sessions are removed as well.
        final primarySessions = await ServerSideSession.db.find(
          session,
          where: (t) => t.authUserId.equals(fixture.primaryUserId),
        );

        final secondarySessions = await ServerSideSession.db.find(
          session,
          where: (t) => t.authUserId.equals(fixture.secondaryUserId),
        );

        expect(primarySessions, hasLength(1));
        expect(secondarySessions, isEmpty);
      },
    );

    test(
      'when the secondary profile has no phone but the moved phone '
      'identity carries it then the primary profile receives the phone',
      () async {
        final session = sessionBuilder.build();
        final now = DateTime.now().toUtc();
        const phone = '966500000702';

        final primaryUser = await const AuthUsers().create(session);
        final secondaryUser = await const AuthUsers().create(session);

        final primaryProfile = await MeerUserProfile.db.insertRow(
          session,
          MeerUserProfile(
            authUserId: primaryUser.id,
            fullName: 'Google Primary',
            phone: '',
            role: 'customer',
            isSeller: false,
            createdAt: now,
          ),
        );

        final secondaryProfile = await MeerUserProfile.db.insertRow(
          session,
          MeerUserProfile(
            authUserId: secondaryUser.id,
            fullName: 'Phone Secondary',
            phone: '',
            role: 'customer',
            isSeller: false,
            createdAt: now,
          ),
        );

        await GoogleAccount.db.insertRow(
          session,
          GoogleAccount(
            authUserId: primaryUser.id,
            email: 'primary-empty-phone@example.com',
            userIdentifier: 'google-sub-empty-phone-primary',
          ),
        );

        await PhoneAuthAccount.db.insertRow(
          session,
          PhoneAuthAccount(
            authUserId: secondaryUser.id,
            phone: phone,
            createdAt: now,
          ),
        );

        await AccountMerger(
          config: createMeerAccountMergeConfig(),
        ).merge(
          session,
          userToKeepId: primaryUser.id,
          userToRemoveId: secondaryUser.id,
        );

        expect(
          await AuthUser.db.findById(session, primaryUser.id),
          isNotNull,
        );
        expect(
          await AuthUser.db.findById(session, secondaryUser.id),
          isNull,
        );

        final phoneAccount = await PhoneAuthAccount.db.findFirstRow(
          session,
          where: (t) => t.phone.equals(phone),
        );

        expect(phoneAccount, isNotNull);
        expect(phoneAccount!.authUserId, primaryUser.id);

        final mergedPrimaryProfile = await MeerUserProfile.db.findById(
          session,
          primaryProfile.id!,
        );

        expect(mergedPrimaryProfile, isNotNull);
        expect(mergedPrimaryProfile!.authUserId, primaryUser.id);
        expect(mergedPrimaryProfile.phone, phone);

        expect(
          await MeerUserProfile.db.findById(session, secondaryProfile.id!),
          isNull,
        );
      },
    );

    test(
      'when the phone identity has an invalid format then the merge '
      'fails and the transaction rolls back',
      () async {
        final session = sessionBuilder.build();
        final now = DateTime.now().toUtc();
        const phone = '12345';

        final primaryUser = await const AuthUsers().create(session);
        final secondaryUser = await const AuthUsers().create(session);

        final primaryProfile = await MeerUserProfile.db.insertRow(
          session,
          MeerUserProfile(
            authUserId: primaryUser.id,
            fullName: 'Google Primary',
            phone: '',
            role: 'customer',
            isSeller: false,
            createdAt: now,
          ),
        );

        final secondaryProfile = await MeerUserProfile.db.insertRow(
          session,
          MeerUserProfile(
            authUserId: secondaryUser.id,
            fullName: 'Phone Secondary',
            phone: '',
            role: 'customer',
            isSeller: false,
            createdAt: now,
          ),
        );

        await GoogleAccount.db.insertRow(
          session,
          GoogleAccount(
            authUserId: primaryUser.id,
            email: 'primary-invalid-phone@example.com',
            userIdentifier: 'google-sub-invalid-phone-primary',
          ),
        );

        await PhoneAuthAccount.db.insertRow(
          session,
          PhoneAuthAccount(
            authUserId: secondaryUser.id,
            phone: phone,
            createdAt: now,
          ),
        );

        await expectLater(
          AccountMerger(
            config: createMeerAccountMergeConfig(),
          ).merge(
            session,
            userToKeepId: primaryUser.id,
            userToRemoveId: secondaryUser.id,
          ),
          throwsA(
            isA<MeerException>().having(
              (error) => error.code,
              'code',
              'INVALID_PHONE_FORMAT',
            ),
          ),
        );

        expect(
          await AuthUser.db.findById(session, primaryUser.id),
          isNotNull,
        );
        expect(
          await AuthUser.db.findById(session, secondaryUser.id),
          isNotNull,
        );

        final phoneAccount = await PhoneAuthAccount.db.findFirstRow(
          session,
          where: (t) => t.phone.equals(phone),
        );

        expect(phoneAccount, isNotNull);
        expect(phoneAccount!.authUserId, secondaryUser.id);

        final storedPrimaryProfile = await MeerUserProfile.db.findById(
          session,
          primaryProfile.id!,
        );

        expect(storedPrimaryProfile, isNotNull);
        expect(storedPrimaryProfile!.authUserId, primaryUser.id);
        expect(storedPrimaryProfile.phone, isEmpty);
        expect(storedPrimaryProfile.fullName, 'Google Primary');

        final storedSecondaryProfile = await MeerUserProfile.db.findById(
          session,
          secondaryProfile.id!,
        );

        expect(storedSecondaryProfile, isNotNull);
        expect(storedSecondaryProfile!.authUserId, secondaryUser.id);
      },
    );

    test(
      'when a merge hook fails after application data processing '
      'then all database changes are rolled back',
      () async {
        final session = sessionBuilder.build();
        final fixture = await _createMergeFixture(session);

        final failingConfig = AccountMergeConfig.custom(
          mergeHooks: [
            AccountMergeConfig.defaultIdpMergeHandler,
            _mergeApplicationDataThenFail,
            AccountMergeConfig.defaultMergeCleanupHandler,
          ],
        );

        await expectLater(
          AccountMerger(config: failingConfig).merge(
            session,
            userToKeepId: fixture.primaryUserId,
            userToRemoveId: fixture.secondaryUserId,
          ),
          throwsA(isA<StateError>()),
        );

        // Both authentication users still exist.
        expect(
          await AuthUser.db.findById(
            session,
            fixture.primaryUserId,
          ),
          isNotNull,
        );

        expect(
          await AuthUser.db.findById(
            session,
            fixture.secondaryUserId,
          ),
          isNotNull,
        );

        // The phone identity transfer is rolled back.
        final phoneAccount = await PhoneAuthAccount.db.findFirstRow(
          session,
          where: (t) => t.phone.equals(fixture.phone),
        );

        expect(phoneAccount, isNotNull);
        expect(phoneAccount!.authUserId, fixture.secondaryUserId);

        // Both Meer profiles remain unchanged.
        final primaryProfile = await MeerUserProfile.db.findById(
          session,
          fixture.primaryProfile.id!,
        );

        final secondaryProfile = await MeerUserProfile.db.findById(
          session,
          fixture.secondaryProfile.id!,
        );

        expect(primaryProfile, isNotNull);
        expect(primaryProfile!.phone, isEmpty);
        expect(primaryProfile.isSeller, isFalse);
        expect(primaryProfile.storeName, isNull);

        expect(secondaryProfile, isNotNull);
        expect(secondaryProfile!.phone, fixture.phone);
        expect(secondaryProfile.isSeller, isTrue);
        expect(
          secondaryProfile.storeName,
          'Secondary Family Store',
        );

        // Product ownership changes are rolled back.
        final product = await Product.db.findById(
          session,
          fixture.primaryProduct.id!,
        );

        expect(product, isNotNull);
        expect(product!.sellerId, fixture.secondaryProfile.id);

        // Favorites remain attached to their original profiles.
        final primaryFavorites = await FavoriteProduct.db.find(
          session,
          where: (t) => t.userId.equals(fixture.primaryProfile.id!),
        );

        final secondaryFavorites = await FavoriteProduct.db.find(
          session,
          where: (t) => t.userId.equals(fixture.secondaryProfile.id!),
        );

        expect(primaryFavorites, hasLength(1));
        expect(secondaryFavorites, hasLength(2));

        // Cart changes are rolled back.
        final primaryCart = await CartItemRecord.db.find(
          session,
          where: (t) => t.userId.equals(fixture.primaryProfile.id!),
        );

        final secondaryCart = await CartItemRecord.db.find(
          session,
          where: (t) => t.userId.equals(fixture.secondaryProfile.id!),
        );

        expect(primaryCart, hasLength(1));
        expect(primaryCart.single.quantity, 3);

        expect(secondaryCart, hasLength(1));
        expect(secondaryCart.single.quantity, 9);

        // The secondary refresh token and session still exist.
        final secondaryRefreshTokens = await RefreshToken.db.find(
          session,
          where: (t) => t.authUserId.equals(fixture.secondaryUserId),
        );

        final secondarySessions = await ServerSideSession.db.find(
          session,
          where: (t) => t.authUserId.equals(fixture.secondaryUserId),
        );

        expect(secondaryRefreshTokens, hasLength(1));
        expect(secondarySessions, hasLength(1));
      },
    );
  });
}

Future<_MergeFixture> _createMergeFixture(Session session) async {
  final now = DateTime.now().toUtc();

  final primaryUser = await const AuthUsers().create(session);
  final secondaryUser = await const AuthUsers().create(session);

  final primaryProfile = await MeerUserProfile.db.insertRow(
    session,
    MeerUserProfile(
      authUserId: primaryUser.id,
      fullName: 'Google Primary',
      phone: '',
      email: 'primary@example.com',
      role: 'customer',
      isSeller: false,
      address: 'Primary personal address',
      latitude: 24.5,
      longitude: 39.6,
      createdAt: now,
    ),
  );

  const phone = '966500000701';

  final secondaryProfile = await MeerUserProfile.db.insertRow(
    session,
    MeerUserProfile(
      authUserId: secondaryUser.id,
      fullName: 'Phone Secondary',
      phone: phone,
      email: 'secondary@example.com',
      role: 'seller',
      isSeller: true,
      address: 'Secondary personal address',
      storeName: 'Secondary Family Store',
      storeDescription: 'Family products',
      storeAddress: 'Secondary store address',
      storeCity: MeerCity.madinah,
      storeDistrict: 'Test District',
      storeLatitude: 24.4,
      storeLongitude: 39.7,
      offersDelivery: true,
      deliveryFee: 12,
      createdAt: now,
    ),
  );

  await GoogleAccount.db.insertRow(
    session,
    GoogleAccount(
      authUserId: primaryUser.id,
      email: 'primary@example.com',
      userIdentifier: 'google-sub-merge-primary',
    ),
  );

  await PhoneAuthAccount.db.insertRow(
    session,
    PhoneAuthAccount(
      authUserId: secondaryUser.id,
      phone: phone,
      createdAt: now,
    ),
  );

  final primaryProduct = await Product.db.insertRow(
    session,
    Product(
      sellerId: secondaryProfile.id!,
      name: 'Primary favorite product',
      description: 'Merge test product',
      price: 30,
      isAvailable: true,
      createdAt: now,
    ),
  );

  final secondaryOnlyFavoriteProduct = await Product.db.insertRow(
    session,
    Product(
      sellerId: secondaryProfile.id!,
      name: 'Secondary only favorite product',
      description: 'Merge test product',
      price: 40,
      isAvailable: true,
      createdAt: now,
    ),
  );

  await FavoriteProduct.db.insertRow(
    session,
    FavoriteProduct(
      userId: primaryProfile.id!,
      productId: primaryProduct.id!,
      createdAt: now,
    ),
  );

  await FavoriteProduct.db.insertRow(
    session,
    FavoriteProduct(
      userId: secondaryProfile.id!,
      productId: primaryProduct.id!,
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

  await CartItemRecord.db.insertRow(
    session,
    CartItemRecord(
      userId: primaryProfile.id!,
      productId: primaryProduct.id!,
      quantity: 3,
      createdAt: now,
      updatedAt: now,
    ),
  );

  await CartItemRecord.db.insertRow(
    session,
    CartItemRecord(
      userId: secondaryProfile.id!,
      productId: primaryProduct.id!,
      quantity: 9,
      createdAt: now,
      updatedAt: now,
    ),
  );

  await _insertAuthArtifacts(session, primaryUser.id);
  await _insertAuthArtifacts(session, secondaryUser.id);

  return _MergeFixture(
    primaryUserId: primaryUser.id,
    secondaryUserId: secondaryUser.id,
    primaryProfile: primaryProfile,
    secondaryProfile: secondaryProfile,
    phone: phone,
    primaryProduct: primaryProduct,
    secondaryOnlyFavoriteProduct: secondaryOnlyFavoriteProduct,
  );
}

Future<void> _insertAuthArtifacts(
  Session session,
  UuidValue authUserId,
) async {
  await RefreshToken.db.insertRow(
    session,
    RefreshToken(
      authUserId: authUserId,
      scopeNames: {'test'},
      method: 'test',
      fixedSecret: ByteData(16),
      rotatingSecretHash: 'test-rotating-secret-hash',
    ),
  );

  await ServerSideSession.db.insertRow(
    session,
    ServerSideSession(
      authUserId: authUserId,
      scopeNames: {'test'},
      sessionKeyHash: ByteData(32),
      sessionKeySalt: ByteData(16),
      method: 'test',
    ),
  );
}

Future<void> _mergeApplicationDataThenFail(
  Session session, {
  required UuidValue userToKeepId,
  required UuidValue userToRemoveId,
  required Transaction transaction,
}) async {
  await MeerAccountMergeService().mergeApplicationData(
    session,
    userToKeepId: userToKeepId,
    userToRemoveId: userToRemoveId,
    transaction: transaction,
  );

  throw StateError('Intentional failure to verify transaction rollback.');
}
