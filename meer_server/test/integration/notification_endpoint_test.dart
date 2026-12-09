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
  });
}
