import 'package:meer_server/src/generated/protocol.dart';

/// أخطاء المصادقة التي تصل إلى التطبيق برمز ثابت ورسالة مفهومة.
class AuthErrors {
  static MeerException rateLimited() => MeerException(
    code: 'OTP_RATE_LIMITED',
    message: 'محاولات كثيرة. يرجى الانتظار قليلًا ثم المحاولة مرة أخرى.',
  );

  static MeerException invalidOtp() => MeerException(
    code: 'INVALID_PHONE_OTP',
    message: 'رمز التحقق غير صحيح أو انتهت صلاحيته.',
  );

  static MeerException invalidPhoneFormat() => MeerException(
    code: 'INVALID_PHONE_FORMAT',
    message: 'صيغة رقم الهاتف غير صحيحة.',
  );

  static MeerException phoneAlreadyInUse() => MeerException(
    code: 'PHONE_ALREADY_IN_USE',
    message: 'رقم الهاتف مرتبط بحساب آخر.',
  );

  static MeerException accountAlreadyHasPhone() => MeerException(
    code: 'ACCOUNT_ALREADY_HAS_PHONE',
    message: 'هذا الحساب مرتبط برقم هاتف بالفعل.',
  );

  static MeerException loginRequired() => MeerException(
    code: 'AUTHENTICATION_REQUIRED',
    message: 'يجب تسجيل الدخول أولاً.',
  );

  static MeerException loginRequiredFirst() => MeerException(
    code: 'AUTHENTICATION_REQUIRED',
    message: 'يجب تسجيل الدخول أولًا.',
  );

  static MeerException notLoggedIn() => MeerException(
    code: 'AUTHENTICATION_REQUIRED',
    message: 'المستخدم غير مسجل الدخول',
  );

  static MeerException profileNotFound() => MeerException(
    code: 'AUTH_USER_PROFILE_NOT_FOUND',
    message: 'لم يتم العثور على ملف المستخدم.',
  );

  static MeerException profileSetupIncomplete() => MeerException(
    code: 'AUTH_USER_PROFILE_NOT_FOUND',
    message: 'لم يتم العثور على ملف المستخدم. أكمل بيانات حسابك أولاً.',
  );

  static MeerException profileRegistrationIncomplete() => MeerException(
    code: 'AUTH_USER_PROFILE_NOT_FOUND',
    message: 'لم يتم العثور على ملف المستخدم. أكمل تسجيل حسابك أولاً.',
  );

  static MeerException profileNotFoundInMeer() => MeerException(
    code: 'AUTH_USER_PROFILE_NOT_FOUND',
    message: 'لم يتم العثور على ملف المستخدم في مِيْر',
  );

  static MeerException invalidPhone() => MeerException(
    code: 'INVALID_PHONE_FORMAT',
    message: 'رقم الهاتف غير صالح.',
  );

  static MeerException accountBlocked() => MeerException(
    code: 'AUTH_ACCOUNT_BLOCKED',
    message: 'هذا الحساب محظور.',
  );

  static MeerException phoneLinkedToDifferentAccount() => MeerException(
    code: 'PHONE_ALREADY_IN_USE',
    message:
        'رقم الهاتف مرتبط بحساب آخر. سجّل الدخول بطريقة الحساب المرتبط أولًا.',
  );

  static MeerException phoneAccountLinkRequired() => MeerException(
    code: 'PHONE_ACCOUNT_LINK_REQUIRED',
    message:
        'يوجد حساب مرتبط بطريقة دخول أخرى. يجب ربط رقم الهاتف بالحساب صراحةً.',
  );

  static MeerException invalidGoogleToken() => MeerException(
    code: 'INVALID_GOOGLE_TOKEN',
    message: 'تعذر التحقق من حساب Google. حاول مرة أخرى.',
  );

  static MeerException phoneNotVerified() => MeerException(
    code: 'PHONE_NOT_VERIFIED',
    message: 'يجب توثيق رقم الهاتف قبل ربط حساب Google.',
  );

  static MeerException googleAccountAlreadyInUse() => MeerException(
    code: 'GOOGLE_ACCOUNT_ALREADY_IN_USE',
    message: 'حساب Google مرتبط بمستخدم آخر.',
  );

  static MeerException accountAlreadyHasGoogle() => MeerException(
    code: 'ACCOUNT_ALREADY_HAS_GOOGLE',
    message: 'هذا الحساب مرتبط بحساب Google آخر بالفعل.',
  );

  static MeerException fullNameRequired() => MeerException(
    code: 'FULL_NAME_REQUIRED',
    message: 'الاسم الكامل مطلوب.',
  );

  static MeerException accountMergePhoneConflict() => MeerException(
    code: 'ACCOUNT_MERGE_PHONE_CONFLICT',
    message: 'لا يمكن دمج الحسابين لأن لكل حساب رقم هاتف مختلفًا.',
  );

  static MeerException accountMergeSellerConflict() => MeerException(
    code: 'ACCOUNT_MERGE_SELLER_CONFLICT',
    message: 'لا يمكن دمج حسابين لكل منهما متجر.',
  );

  static MeerException googleAccountMergeUnavailable() => MeerException(
    code: 'GOOGLE_ACCOUNT_MERGE_UNAVAILABLE',
    message: 'تعذر إكمال دمج حساب Google. أعد محاولة ربط الحساب.',
  );

  static MeerException googleAccountRequired() => MeerException(
    code: 'GOOGLE_ACCOUNT_REQUIRED',
    message: 'هذا الحساب غير مرتبط بحساب Google.',
  );

  static MeerException phoneAccountMergeUnavailable() => MeerException(
    code: 'PHONE_ACCOUNT_MERGE_UNAVAILABLE',
    message: 'تعذر إكمال دمج الحساب. أعد محاولة ربط رقم الهاتف.',
  );
}
