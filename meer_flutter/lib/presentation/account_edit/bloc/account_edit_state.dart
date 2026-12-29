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
}
