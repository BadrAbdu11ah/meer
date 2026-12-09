import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/services/notification_test_guard.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

void main() {
  group('NotificationTestGuard', () {
    for (final runMode in [
      ServerpodRunMode.development,
      ServerpodRunMode.test,
    ]) {
      test('allows $runMode mode', () {
        expect(
          () => NotificationTestGuard.ensureEnabled(runMode),
          returnsNormally,
        );
      });
    }

    for (final runMode in [
      ServerpodRunMode.staging,
      ServerpodRunMode.production,
      'unsupported',
    ]) {
      test('rejects $runMode mode with a structured error', () {
        expect(
          () => NotificationTestGuard.ensureEnabled(runMode),
          throwsA(
            isA<MeerException>()
                .having(
                  (error) => error.code,
                  'code',
                  'NOTIFICATION_TEST_DISABLED',
                )
                .having(
                  (error) => error.message,
                  'message',
                  'الإشعارات التجريبية متاحة في بيئة التطوير فقط.',
                ),
          ),
        );
      });
    }
  });
}
