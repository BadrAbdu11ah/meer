part of 'checkout_bloc.dart';

@freezed
sealed class CheckoutEvent with _$CheckoutEvent {
  const factory CheckoutEvent.started({
    required int sellerId,
  }) = CheckoutStarted;

  const factory CheckoutEvent.locationRequested() = CheckoutLocationRequested;

  const factory CheckoutEvent.fulfillmentMethodChanged({
    required String method,
  }) = CheckoutFulfillmentMethodChanged;

  const factory CheckoutEvent.submitted({
    required List<CartItem> items,
    String? deliveryAddress,
    double? latitude,
    double? longitude,
  }) = CheckoutSubmitted;

  /// مزامنة حالة ربط الهاتف القادمة من PhoneLinkBloc.
  ///
  /// [ready] تعني أن PhoneLinkBloc حمّل LinkedAuthMethods بنجاح؛
  /// أي قيمة أخرى تعتبر حالة التوثيق غير مؤكدة.
  const factory CheckoutEvent.phoneLinkStatusChanged({
    required bool ready,
    required bool phoneLinked,
  }) = CheckoutPhoneLinkStatusChanged;

  const factory CheckoutEvent.addressChanged({
    required String address,
  }) = CheckoutAddressChanged;
}
