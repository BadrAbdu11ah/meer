part of 'checkout_bloc.dart';

@freezed
sealed class CheckoutState with _$CheckoutState {
  const factory CheckoutState.initial() = CheckoutInitial;

  const factory CheckoutState.locating() = CheckoutLocating;

  const factory CheckoutState.ready({
    String? address,
    double? latitude,
    double? longitude,

    // إعدادات الأسرة.
    @Default(false) bool sellerOffersDelivery,
    @Default(0) double sellerDeliveryFee,

    // طريقة التنفيذ المختارة.
    @Default('pickup') String fulfillmentMethod,

    // بيانات الهاتف: مصدرها PhoneLinkBloc عبر حدث
    // phoneLinkStatusChanged. phoneLinkReady=false يعني أن حالة
    // التوثيق غير مؤكدة بعد، ولا يجوز إنشاء الطلب.
    @Default(false) bool phoneLinkReady,
    @Default(false) bool isPhoneLinked,

    String? errorMessage,
  }) = CheckoutReady;

  const factory CheckoutState.submitting() = CheckoutSubmitting;

  const factory CheckoutState.success(OrderInfo order) = CheckoutSuccess;

  const factory CheckoutState.failure(String message) = CheckoutFailure;
}
