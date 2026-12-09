import 'package:meer_server/src/generated/protocol.dart';

class NotificationErrors {
  static MeerException invalidInstallationId() => MeerException(
    code: 'NOTIFICATION_INVALID_INSTALLATION_ID',
    message: 'معرّف تثبيت الجهاز غير صالح.',
  );

  static MeerException unsupportedPlatform() => MeerException(
    code: 'NOTIFICATION_UNSUPPORTED_PLATFORM',
    message: 'منصة الجهاز غير مدعومة.',
  );
}
