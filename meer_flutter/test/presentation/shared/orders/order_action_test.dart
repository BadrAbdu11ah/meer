import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/presentation/shared/orders/order_action.dart';
import 'package:meer_flutter/repository/order_repository.dart';

void main() {
  group('OrderAction', () {
    test('customer can cancel only pending orders', () {
      final pending = _presentation(
        status: 'pending',
        isSellerView: false,
      );
      final preparing = _presentation(
        status: 'preparing',
        isSellerView: false,
      );

      expect(OrderAction.cancel.isAllowedFor(pending), isTrue);
      expect(OrderAction.cancel.isAllowedFor(preparing), isFalse);

      for (final action in [
        OrderAction.accept,
        OrderAction.reject,
        OrderAction.markReady,
        OrderAction.markCompleted,
      ]) {
        expect(action.isAllowedFor(pending), isFalse);
      }
    });

    test('seller actions are allowed according to order status', () {
      final pending = _presentation(
        status: 'pending',
        isSellerView: true,
      );
      final preparing = _presentation(
        status: 'preparing',
        isSellerView: true,
      );
      final ready = _presentation(
        status: 'ready',
        isSellerView: true,
      );
      final completed = _presentation(
        status: 'completed',
        isSellerView: true,
      );

      expect(OrderAction.accept.isAllowedFor(pending), isTrue);
      expect(OrderAction.reject.isAllowedFor(pending), isTrue);

      expect(OrderAction.markReady.isAllowedFor(preparing), isTrue);
      expect(OrderAction.markCompleted.isAllowedFor(ready), isTrue);

      expect(OrderAction.cancel.isAllowedFor(pending), isFalse);
      expect(OrderAction.accept.isAllowedFor(preparing), isFalse);
      expect(OrderAction.reject.isAllowedFor(ready), isFalse);

      for (final action in OrderAction.values) {
        expect(action.isAllowedFor(completed), isFalse);
      }
    });

    test('executes the correct repository method for every action', () async {
      final cases = <(OrderAction, String)>[
        (OrderAction.cancel, 'cancel'),
        (OrderAction.accept, 'accept'),
        (OrderAction.reject, 'reject'),
        (OrderAction.markReady, 'ready'),
        (OrderAction.markCompleted, 'completed'),
      ];

      for (final (action, expectedMethod) in cases) {
        final repository = _FakeOrderRepository();

        final result = await action.execute(
          repository: repository,
          orderId: 42,
        );

        expect(result.isRight(), isTrue);
        expect(repository.lastMethod, expectedMethod);
        expect(repository.lastOrderId, 42);
      }
    });

    test('provides the correct success message for every action', () {
      expect(
        OrderAction.cancel.successMessage,
        'تم إلغاء الطلب بنجاح.',
      );
      expect(
        OrderAction.accept.successMessage,
        'تم قبول الطلب.',
      );
      expect(
        OrderAction.reject.successMessage,
        'تم رفض الطلب.',
      );
      expect(
        OrderAction.markReady.successMessage,
        'تم تأكيد جاهزية الطلب.',
      );
      expect(
        OrderAction.markCompleted.successMessage,
        'تم تأكيد تسليم الطلب للمشتري.',
      );
    });
  });
}

class _FakeOrderRepository extends OrderRepository {
  String? lastMethod;
  int? lastOrderId;

  Future<Either<Failure, bool>> _record(
    String method,
    int orderId,
  ) async {
    lastMethod = method;
    lastOrderId = orderId;
    return const Right(true);
  }

  @override
  Future<Either<Failure, bool>> cancelMyOrder(int orderId) {
    return _record('cancel', orderId);
  }

  @override
  Future<Either<Failure, bool>> acceptMyOrder(int orderId) {
    return _record('accept', orderId);
  }

  @override
  Future<Either<Failure, bool>> rejectMyOrder(int orderId) {
    return _record('reject', orderId);
  }

  @override
  Future<Either<Failure, bool>> markMyOrderReady(int orderId) {
    return _record('ready', orderId);
  }

  @override
  Future<Either<Failure, bool>> markMyOrderCompleted(int orderId) {
    return _record('completed', orderId);
  }
}

OrderPresentation _presentation({
  required String status,
  required bool isSellerView,
}) {
  return OrderPresentation(
    order: OrderInfo(
      id: 42,
      customerId: 7,
      sellerId: 9,
      status: status,
      totalAmount: 50,
      createdAt: DateTime.utc(2026, 1, 1),
    ),
    counterpartyName: 'طرف تجريبي',
    isSellerView: isSellerView,
  );
}
