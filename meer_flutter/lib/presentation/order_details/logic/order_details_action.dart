import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/repository/order_repository.dart';

enum OrderDetailsAction {
  cancel,
  accept,
  reject,
  markReady,
  markCompleted,
}

extension OrderDetailsActionX on OrderDetailsAction {
  /// Determines whether the action is allowed for the current order.
  bool isAllowedFor(OrderPresentation presentation) {
    final status = presentation.order.status;

    if (!presentation.isSellerView) {
      return this == OrderDetailsAction.cancel && status == 'pending';
    }

    return switch (this) {
      OrderDetailsAction.accept ||
      OrderDetailsAction.reject => status == 'pending',
      OrderDetailsAction.markReady => status == 'preparing',
      OrderDetailsAction.markCompleted => status == 'ready',
      OrderDetailsAction.cancel => false,
    };
  }

  /// Executes the requested order action.
  Future<Either<Failure, bool>> execute({
    required OrderRepository repository,
    required int orderId,
  }) {
    return switch (this) {
      OrderDetailsAction.cancel => repository.cancelMyOrder(orderId),
      OrderDetailsAction.accept => repository.acceptMyOrder(orderId),
      OrderDetailsAction.reject => repository.rejectMyOrder(orderId),
      OrderDetailsAction.markReady => repository.markMyOrderReady(orderId),
      OrderDetailsAction.markCompleted => repository.markMyOrderCompleted(
        orderId,
      ),
    };
  }

  /// Success message displayed after the action completes.
  String get successMessage {
    return switch (this) {
      OrderDetailsAction.cancel => 'تم إلغاء الطلب بنجاح.',
      OrderDetailsAction.accept => 'تم قبول الطلب.',
      OrderDetailsAction.reject => 'تم رفض الطلب.',
      OrderDetailsAction.markReady => 'تم تأكيد جاهزية الطلب.',
      OrderDetailsAction.markCompleted => 'تم تأكيد تسليم الطلب للمشتري.',
    };
  }
}
