part of 'account_edit_bloc.dart';

@freezed
sealed class AccountEditState with _$AccountEditState {
  const factory AccountEditState.loading() = _AccountEditLoading;

  const factory AccountEditState.loadError(String message) =
      _AccountEditLoadError;

  /// الشاشة جاهزة: الملف الشخصي وطرق تسجيل الدخول محمّلة.
  const factory AccountEditState.ready({
    required MeerUserProfile profile,
    required LinkedAuthMethods authMethods,
  }) = _AccountEditReady;

  const factory AccountEditState.saving() = _AccountEditSaving;

  /// نُجح الحفظ؛ تستمع الشاشة لإغلاقها وتحديث الحساب.
  const factory AccountEditState.saved(MeerUserProfile profile) =
      _AccountEditSaved;

  const factory AccountEditState.saveError(String message) =
      _AccountEditSaveError;

  /// جارٍ تحديد الموقع الحالي عبر خدمة الموقع.
  const factory AccountEditState.locating() = _AccountEditLocating;

  /// تم تحديد الإحداثيات؛ تملأها الشاشة في حقول النموذج.
  const factory AccountEditState.locationFound({
    required double latitude,
    required double longitude,
  }) = _AccountEditLocationFound;

  const factory AccountEditState.locationError(String message) =
      _AccountEditLocationError;

  /// جارٍ اختيار حساب Google وإتمام الربط.
  const factory AccountEditState.linkingGoogle() = _AccountEditLinkingGoogle;

  /// تم ربط Google؛ تُحدَّث طرق تسجيل الدخول في الواجهة.
  const factory AccountEditState.googleLinked(LinkedAuthMethods methods) =
      _AccountEditGoogleLinked;

  /// ألغى المستخدم اختيار حساب Google.
  const factory AccountEditState.googleLinkCancelled() =
      _AccountEditGoogleLinkCancelled;

  /// ينتظر موافقة المستخدم على دمج الحسابين.
  const factory AccountEditState.googleMergeConfirmationRequired(
    GoogleMergeConfirmationDetails details,
  ) = _AccountEditGoogleMergeConfirmationRequired;

  /// اكتمل الدمج وتم تنظيف الجلسة المحلية.
  const factory AccountEditState.googleMergeCompleted() =
      _AccountEditGoogleMergeCompleted;

  const factory AccountEditState.googleLinkError(String message) =
      _AccountEditGoogleLinkError;

  /// جارٍ إرسال OTP لربط رقم الهاتف بالحساب الحالي.
  const factory AccountEditState.sendingPhoneLinkOtp() =
      _AccountEditSendingPhoneLinkOtp;

  /// أُرسل OTP بنجاح؛ تعرض الشاشة حقل إدخال رمز التحقق.
  const factory AccountEditState.phoneLinkOtpSent(String phone) =
      _AccountEditPhoneLinkOtpSent;

  /// جارٍ التحقق من رمز OTP وإتمام الربط أو طلب الدمج.
  const factory AccountEditState.verifyingPhoneLink() =
      _AccountEditVerifyingPhoneLink;

  /// رُبط رقم الهاتف بالحساب الحالي مباشرة.
  const factory AccountEditState.phoneLinkLinked(LinkedAuthMethods methods) =
      _AccountEditPhoneLinkLinked;

  /// رقم الهاتف مملوك لحساب هاتف مستقل؛ ينتظر موافقة المستخدم على الدمج.
  const factory AccountEditState.phoneMergeConfirmationRequired(
    PhoneMergeConfirmationDetails details,
  ) = _AccountEditPhoneMergeConfirmationRequired;

  /// اكتمل دمج حساب الهاتف في الحساب الحالي وبقيت الجلسة فعالة.
  const factory AccountEditState.phoneMergeCompleted(
    LinkedAuthMethods methods,
  ) = _AccountEditPhoneMergeCompleted;

  /// أكّد الخادم الدمج لكن تعذّر تحديث طرق المصادقة محليًا؛
  /// تُعرض كنجاح لأن الدمج نفسه تم على الخادم.
  const factory AccountEditState.phoneMergeCompletedUnverified() =
      _AccountEditPhoneMergeCompletedUnverified;

  /// تعذّر تحديد نتيجة تأكيد الدمج (انقطاع اتصال مع فشل الاستعلام)؛
  /// ليست فشلًا مؤكدًا ولا نجاحًا مؤكدًا.
  const factory AccountEditState.phoneLinkOutcomeUnknown() =
      _AccountEditPhoneLinkOutcomeUnknown;

  /// أُلغي طلب دمج حساب الهاتف.
  const factory AccountEditState.phoneLinkCancelled() =
      _AccountEditPhoneLinkCancelled;

  /// فشل أي خطوة في تدفق ربط الهاتف.
  const factory AccountEditState.phoneLinkError(String message) =
      _AccountEditPhoneLinkError;
}
