import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/repository/order_repository.dart';

enum OrderAction {
  cancel,
  accept,
  reject,
  markReady,
  markCompleted,
}

extension OrderActionX on OrderAction {
  /// Determines whether the action is allowed for the current order.
  bool isAllowedFor(OrderPresentation presentation) {
    final status = presentation.order.status;

    if (!presentation.isSellerView) {
      return this == OrderAction.cancel && status == 'pending';
    }

    return switch (this) {
      OrderAction.accept || OrderAction.reject => status == 'pending',
      OrderAction.markReady => status == 'preparing',
      OrderAction.markCompleted => status == 'ready',
      OrderAction.cancel => false,
    };
  }

  /// Executes the requested order action.
  Future<Either<Failure, bool>> execute({
    required OrderRepository repository,
    required int orderId,
  }) {
    return switch (this) {
      OrderAction.cancel => repository.cancelMyOrder(orderId),
      OrderAction.accept => repository.acceptMyOrder(orderId),
      OrderAction.reject => repository.rejectMyOrder(orderId),
      OrderAction.markReady => repository.markMyOrderReady(orderId),
      OrderAction.markCompleted => repository.markMyOrderCompleted(
        orderId,
      ),
    };
  }

  /// Success message displayed after the action completes.
  String get successMessage {
    return switch (this) {
      OrderAction.cancel => 'تم إلغاء الطلب بنجاح.',
      OrderAction.accept => 'تم قبول الطلب.',
      OrderAction.reject => 'تم رفض الطلب.',
      OrderAction.markReady => 'تم تأكيد جاهزية الطلب.',
      OrderAction.markCompleted => 'تم تأكيد تسليم الطلب للمشتري.',
    };
  }
}
