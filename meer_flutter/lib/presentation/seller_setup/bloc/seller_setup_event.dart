part of 'seller_setup_bloc.dart';

@freezed
sealed class SellerSetupEvent with _$SellerSetupEvent {
  const factory SellerSetupEvent.submitted({
    required String storeName,
    required String? storeDescription,
    required String storeAddress,
    required MeerCity city,
    required String? district,
    required double latitude,
    required double longitude,
    required bool offersDelivery,
    required double deliveryFee,

    /// true عند تعديل بيانات بائع موجود؛ في هذه الحالة لا تُطبَّق
    /// بوابة ربط الهاتف لأن الخادم يقبل الحفظ بصيغة profile.phone.
    required bool isEditing,
  }) = _SellerSetupSubmitted;

  /// زر «استخدم موقعي الحالي» لتعبئة إحداثيات المتجر.
  const factory SellerSetupEvent.locationRequested() =
      _SellerSetupLocationRequested;

  /// مزامنة حالة ربط الهاتف القادمة من PhoneLinkBloc.
  ///
  /// ready=false يعني أن LinkedAuthMethods لم تُحمّل بعد أو فشل
  /// تحميلها، وبالتالي حالة التوثيق غير مؤكدة وتمنع التفعيل.
  const factory SellerSetupEvent.phoneLinkStatusChanged({
    required bool ready,
    required bool phoneLinked,
  }) = _SellerSetupPhoneLinkStatusChanged;
}
