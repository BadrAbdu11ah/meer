import 'package:meer_server/src/generated/protocol.dart';

class ImageErrors {
  static MeerException invalidType() => MeerException(
    code: 'IMAGE_INVALID_TYPE',
    message: 'صيغة الصورة غير مدعومة. استخدم JPG أو PNG أو WebP.',
  );

  static MeerException tooLarge() => MeerException(
    code: 'IMAGE_TOO_LARGE',
    message: 'حجم الصورة يتجاوز الحد المسموح به وهو 5 ميجابايت.',
  );

  static MeerException invalidPath() => MeerException(
    code: 'IMAGE_INVALID_PATH',
    message: 'مسار الصورة غير صالح.',
  );

  static MeerException uploadVerificationFailed() => MeerException(
    code: 'IMAGE_UPLOAD_FAILED',
    message: 'تعذر التحقق من رفع الصورة. حاول مرة أخرى.',
  );
}
