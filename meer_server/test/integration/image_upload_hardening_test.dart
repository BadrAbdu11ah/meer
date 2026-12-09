import 'dart:typed_data';

import 'package:meer_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given a seller image upload', (sessionBuilder, endpoints) {
    late TestSessionBuilder sellerSession;
    late MeerUserProfile seller;

    setUp(() async {
      final session = sessionBuilder.build();
      final authUser = await const AuthUsers().create(session);
      seller = await MeerUserProfile.db.insertRow(
        session,
        MeerUserProfile(
          authUserId: authUser.id,
          fullName: 'مستخدم تجريبي',
          phone: '966500000821',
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
      sellerSession = sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          authUser.id.toString(),
          {},
        ),
      );
    });

    test(
      'when verifying an oversized image then it is rejected and removed',
      () async {
        final filePath =
            'product-images/${seller.id}/oversized-'
            '${DateTime.now().microsecondsSinceEpoch}.png';
        final session = sessionBuilder.build();
        await DatabaseCloudStorage('public').storeUnverifiedFile(
          session: session,
          path: filePath,
          byteData: ByteData(5 * 1024 * 1024 + 1),
        );

        try {
          await expectLater(
            endpoints.image.verifyProductImageUpload(sellerSession, filePath),
            throwsA(
              isA<MeerException>().having(
                (error) => error.code,
                'code',
                'IMAGE_TOO_LARGE',
              ),
            ),
          );
          expect(
            await session.storage.fileExists(
              storageId: 'public',
              path: filePath,
            ),
            isFalse,
          );
        } finally {
          await session.storage.deleteFile(
            storageId: 'public',
            path: filePath,
          );
        }
      },
    );
  });
}
