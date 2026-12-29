part of 'checkout_bloc.dart';

extension CheckoutSetupHandlers on CheckoutBloc {
  /// تحميل موقع التوصيل المحفوظ في ملف المستخدم.
  Future<void> _onStarted(
    CheckoutStarted event,
    Emitter<CheckoutState> emit,
  ) async {
    // تحميل معلومات الأسرة أولاً.
    final sellerResult = await _sellerRepository.getPublicSellerInfo(
      sellerId: event.sellerId,
    );

    final seller = sellerResult.fold(
      (failure) => null,
      (profile) => profile,
    );

    if (seller == null) {
      final message = sellerResult.fold(
        (failure) => failure.message,
        (_) => 'تعذر تحميل معلومات الأسرة.',
      );

      emit(CheckoutState.failure(message));
      return;
    }

    // تحميل بيانات العميل المحفوظة.
    final result = await _sellerRepository.getMyProfile();

    final saved = result
        .fold<
          ({
            String? address,
            double? latitude,
            double? longitude,
          })?
        >(
          (_) => null,
          (profile) => (
            address: profile.address,
            latitude: profile.latitude,
            longitude: profile.longitude,
          ),
        );

    // الموقع المحفوظ فقط. لا نطلب إذن الموقع عند فتح الصفحة،
    // لأن الاستلام هو الاختيار الافتراضي ولا يحتاج موقعًا.
    final latitude = saved?.latitude;
    final longitude = saved?.longitude;

    emit(
      CheckoutState.ready(
        address: saved?.address,
        latitude: latitude,
        longitude: longitude,
        sellerOffersDelivery: seller.offersDelivery,
        sellerDeliveryFee: seller.deliveryFee,
        fulfillmentMethod: 'pickup',
      ),
    );
  }

  /// تحديث حالة ربط الهاتف القادمة من PhoneLinkBloc.
  ///
  /// يُحفظ داخل CheckoutReady فقط؛ حالات التنفيذ العابرة
  /// (submitting/success/failure) لا تُمسّ.
  void _onPhoneLinkStatusChanged(
    CheckoutPhoneLinkStatusChanged event,
    Emitter<CheckoutState> emit,
  ) {
    final current = state;

    if (current is! CheckoutReady) return;

    if (current.phoneLinkReady == event.ready &&
        current.isPhoneLinked == event.phoneLinked) {
      return;
    }

    emit(
      current.copyWith(
        phoneLinkReady: event.ready,
        isPhoneLinked: event.phoneLinked,
      ),
    );
  }

  Future<void> _onLocationRequested(
    CheckoutLocationRequested event,
    Emitter<CheckoutState> emit,
  ) async {
    final previousState = state;
    emit(const CheckoutState.locating());

    final current = await _locationService.currentCoordinates();

    if (current == null) {
      const message =
          'تعذر تحديد موقعك. تأكد من تفعيل الموقع ومن السماح للتطبيق بالوصول إليه.';

      if (previousState is CheckoutReady) {
        emit(previousState.copyWith(errorMessage: message));
      } else {
        emit(const CheckoutState.failure(message));
      }
      return;
    }

    if (previousState is CheckoutReady) {
      emit(
        previousState.copyWith(
          latitude: current.latitude,
          longitude: current.longitude,
          errorMessage: null,
        ),
      );
    } else {
      emit(
        CheckoutState.ready(
          latitude: current.latitude,
          longitude: current.longitude,
        ),
      );
    }
  }

  void _onFulfillmentMethodChanged(
    CheckoutFulfillmentMethodChanged event,
    Emitter<CheckoutState> emit,
  ) {
    final current = state;

    if (current is! CheckoutReady) return;

    if (event.method != 'delivery' && event.method != 'pickup') {
      return;
    }

    // لا تسمح باختيار التوصيل إذا كانت الأسرة لا توفره.
    if (event.method == 'delivery' && !current.sellerOffersDelivery) {
      emit(
        current.copyWith(
          errorMessage: 'هذه الأسرة لا توفر خدمة التوصيل.',
        ),
      );
      return;
    }

    emit(
      current.copyWith(
        fulfillmentMethod: event.method,
        errorMessage: null,
      ),
    );

    // التوصيل يحتاج موقع العميل: نطلبه الآن إن لم يكن محفوظًا.
    if (event.method == 'delivery' &&
        (current.latitude == null || current.longitude == null)) {
      add(const CheckoutEvent.locationRequested());
    }
  }

  void _onAddressChanged(
    CheckoutAddressChanged event,
    Emitter<CheckoutState> emit,
  ) {
    final current = state;

    if (current is! CheckoutReady) return;

    emit(
      current.copyWith(
        // الإحداثيات تصف مكان العميل، فلا تُمسح بتعديل نص العنوان.
        address: event.address,
        errorMessage: null,
      ),
    );
  }
}
