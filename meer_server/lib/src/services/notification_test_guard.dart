import 'package:meer_server/src/errors/notification_errors.dart';
import 'package:serverpod/serverpod.dart';

class NotificationTestGuard {
  static void ensureEnabled(String runMode) {
    if (runMode == ServerpodRunMode.development ||
        runMode == ServerpodRunMode.test) {
      return;
    }

    throw NotificationErrors.testNotificationsDisabled();
  }
}
