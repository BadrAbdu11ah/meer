part of 'account_edit_bloc.dart';

@freezed
sealed class AccountEditEvent with _$AccountEditEvent {
  /// تحميل البيانات الأولية: الملف الشخصي وطرق تسجيل الدخول.
  const factory AccountEditEvent.started() = _AccountEditStarted;

  /// حفظ الاسم وعنوان التوصيل والموقع الشخصي.
  const factory AccountEditEvent.saveRequested({
    required String fullName,
    required String? address,
    required double? latitude,
    required double? longitude,
  }) = _AccountEditSaveRequested;

  /// زر «استخدام موقعي الحالي» لتعبئة إحداثيات التوصيل.
  const factory AccountEditEvent.currentLocationRequested() =
      _AccountEditCurrentLocationRequested;

  /// بدء تدفق اختيار حساب Google وربطه بالحساب الحالي.
  const factory AccountEditEvent.googleLinkRequested() =
      _AccountEditGoogleLinkRequested;

  /// موافقة المستخدم على دمج حساب Google مع الحساب الحالي.
  const factory AccountEditEvent.googleMergeConfirmationAccepted() =
      _AccountEditGoogleMergeConfirmationAccepted;

  /// إلغاء المستخدم لطلب دمج الحسابين.
  const factory AccountEditEvent.googleMergeConfirmationCancelled() =
      _AccountEditGoogleMergeConfirmationCancelled;
}
