import 'package:meer_server/src/generated/protocol.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given the test notification endpoint', (
    sessionBuilder,
    endpoints,
  ) {
    test('requires an authenticated user', () async {
      await expectLater(
        endpoints.notification.sendTestNotificationToMyDevices(sessionBuilder),
        throwsA(
          isA<ServerpodUnauthenticatedException>(),
        ),
      );
    });

    test('allows an authenticated user in test mode', () async {
      final authenticatedSession = sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          '00000000-0000-4000-8000-000000000001',
          {},
        ),
      );

      expect(
        await endpoints.notification.sendTestNotificationToMyDevices(
          authenticatedSession,
        ),
        0,
      );
    });

    group('registerInstallation', () {
      test('requires an authenticated user', () async {
        await expectLater(
          endpoints.notification.registerInstallation(
            sessionBuilder,
            'fid-1',
            'android',
          ),
          throwsA(isA<ServerpodUnauthenticatedException>()),
        );
      });

      test('rejects an invalid installation id', () async {
        final session = sessionBuilder.copyWith(
          authentication: AuthenticationOverride.authenticationInfo(
            '00000000-0000-4000-8000-000000000001',
            {},
          ),
        );

        for (final invalidId in ['', '   ', 'has space', 'x' * 257]) {
          await expectLater(
            endpoints.notification.registerInstallation(
              session,
              invalidId,
              'android',
            ),
            throwsA(isA<MeerException>()),
          );
        }
      });

      test('rejects an unsupported platform', () async {
        final session = sessionBuilder.copyWith(
          authentication: AuthenticationOverride.authenticationInfo(
            '00000000-0000-4000-8000-000000000001',
            {},
          ),
        );

        await expectLater(
          endpoints.notification.registerInstallation(
            session,
            'fid-1',
            'web',
          ),
          throwsA(isA<MeerException>()),
        );
      });

      test(
        'upserts the installation and transfers it to the latest account',
        () async {
          final setupSession = sessionBuilder.build();

          final userA = await const AuthUsers().create(setupSession);
          final userB = await const AuthUsers().create(setupSession);

          final sessionA = sessionBuilder.copyWith(
            authentication: AuthenticationOverride.authenticationInfo(
              userA.id.toString(),
              {},
            ),
          );
          final sessionB = sessionBuilder.copyWith(
            authentication: AuthenticationOverride.authenticationInfo(
              userB.id.toString(),
              {},
            ),
          );

          await endpoints.notification.registerInstallation(
            sessionA,
            'fid-shared',
            'android',
          );

          // حساب آخر يسجل نفس معرّف التثبيت (مثلاً بعد تبديل الحساب).
          await endpoints.notification.registerInstallation(
            sessionB,
            'fid-shared',
            'IOS',
          );

          final rows = await UserDeviceInstallation.db.find(
            setupSession,
            where: (t) => t.installationId.equals('fid-shared'),
          );

          expect(rows, hasLength(1));
          expect(rows.single.authUserId, userB.id);
          expect(rows.single.platform, 'ios');
        },
      );
    });

    group('unregisterInstallation', () {
      test('requires an authenticated user', () async {
        await expectLater(
          endpoints.notification.unregisterInstallation(
            sessionBuilder,
            'fid-1',
          ),
          throwsA(isA<ServerpodUnauthenticatedException>()),
        );
      });

      test(
        'only removes the installation owned by the calling account',
        () async {
          final setupSession = sessionBuilder.build();

          final userA = await const AuthUsers().create(setupSession);
          final userB = await const AuthUsers().create(setupSession);

          final sessionA = sessionBuilder.copyWith(
            authentication: AuthenticationOverride.authenticationInfo(
              userA.id.toString(),
              {},
            ),
          );
          final sessionB = sessionBuilder.copyWith(
            authentication: AuthenticationOverride.authenticationInfo(
              userB.id.toString(),
              {},
            ),
          );

          await endpoints.notification.registerInstallation(
            sessionA,
            'fid-owned',
            'android',
          );
          await endpoints.notification.registerInstallation(
            sessionB,
            'fid-owned',
            'android',
          );

          // المستخدم A لا يستطيع حذف تسجيل أصبح مملوكًا للمستخدم B.
          await endpoints.notification.unregisterInstallation(
            sessionA,
            'fid-owned',
          );

          var rows = await UserDeviceInstallation.db.find(
            setupSession,
            where: (t) => t.installationId.equals('fid-owned'),
          );
          expect(rows, hasLength(1));
          expect(rows.single.authUserId, userB.id);

          await endpoints.notification.unregisterInstallation(
            sessionB,
            'fid-owned',
          );

          rows = await UserDeviceInstallation.db.find(
            setupSession,
            where: (t) => t.installationId.equals('fid-owned'),
          );
          expect(rows, isEmpty);
        },
      );
    });
  });
}
