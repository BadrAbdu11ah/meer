part of 'checkout_bloc.dart';

extension CheckoutSubmissionHandlers on CheckoutBloc {
  Future<void> _onSubmitted(
    CheckoutSubmitted event,
    Emitter<CheckoutState> emit,
  ) async {
    final readyState = state;

    if (readyState is! CheckoutReady) return;

    // السماح يتطلب ready=true (اكتملت مزامنة PhoneLinkBloc) و
    // phoneLinked=true؛ رقم الملف الشخصي وحده لا يثبت التوثيق.
    if (!readyState.phoneLinkReady || !readyState.isPhoneLinked) {
      emit(
        readyState.copyWith(
          errorMessage: 'يجب توثيق رقم هاتفك قبل تأكيد الطلب.',
        ),
      );
      return;
    }

    if (event.items.isEmpty) {
      emit(
        readyState.copyWith(
          errorMessage: 'السلة فارغة، أضف منتجات أولاً.',
        ),
      );
      return;
    }

    final fulfillmentMethod = readyState.fulfillmentMethod;

    final isDelivery = fulfillmentMethod == 'delivery';

    if (isDelivery && !readyState.sellerOffersDelivery) {
      emit(
        readyState.copyWith(
          errorMessage: 'هذه الأسرة لا توفر خدمة التوصيل.',
        ),
      );
      return;
    }

    // عنوان العميل مطلوب للتوصيل فقط.
    final address = isDelivery ? event.deliveryAddress?.trim() : null;

    if (isDelivery && (address == null || address.isEmpty)) {
      emit(
        readyState.copyWith(
          errorMessage: 'يرجى إدخال عنوان التوصيل.',
        ),
      );
      return;
    }

    // التحقق من الإحداثيات عند التوصيل فقط.
    final latitude = isDelivery ? event.latitude : null;
    final longitude = isDelivery ? event.longitude : null;

    if (isDelivery && (latitude == null) != (longitude == null)) {
      emit(
        readyState.copyWith(
          errorMessage: 'بيانات موقع التوصيل غير مكتملة.',
        ),
      );
      return;
    }

    emit(const CheckoutState.submitting());

    try {
      final requestedItems = <OrderItemRequest>[];

      for (final item in event.items) {
        final productId = item.product.id;

        if (productId == null || item.quantity <= 0) {
          emit(
            readyState.copyWith(
              errorMessage: 'توجد بيانات غير صحيحة لأحد منتجات السلة.',
            ),
          );
          return;
        }

        requestedItems.add(
          OrderItemRequest(
            productId: productId,
            quantity: item.quantity,
          ),
        );
      }

      final result = await _orderRepository.createOrder(
        items: requestedItems,
        fulfillmentMethod: fulfillmentMethod,
        deliveryAddress: address,
        deliveryLatitude: latitude,
        deliveryLongitude: longitude,
      );

      OrderInfo? createdOrder;
      String? failureMessage;

      result.fold(
        (failure) => failureMessage = failure.message,
        (order) => createdOrder = order,
      );

      final order = createdOrder;

      if (order == null) {
        emit(
          readyState.copyWith(
            errorMessage: failureMessage ?? 'تعذر إنشاء الطلب. حاول مرة أخرى.',
          ),
        );
        return;
      }

      emit(CheckoutState.success(order));

      // نحفظ عنوان وموقع العميل عند إنشاء طلب توصيل فقط.
      // فشل الحفظ لا يؤثر على الطلب المنشأ.
      if (isDelivery && latitude != null && longitude != null) {
        try {
          await _sellerRepository.updateMyDeliveryLocation(
            address: address!,
            latitude: latitude,
            longitude: longitude,
          );
        } catch (error, stackTrace) {
          _reportUnexpectedError(error, stackTrace);
        }
      }
    } catch (error, stackTrace) {
      _reportUnexpectedError(error, stackTrace);

      emit(
        readyState.copyWith(
          errorMessage: 'حدث خطأ أثناء إرسال الطلب. حاول مرة أخرى.',
        ),
      );
    }
  }
}
