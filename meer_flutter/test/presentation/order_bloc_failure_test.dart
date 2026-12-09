import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/presentation/customer_orders/bloc/customer_orders_bloc.dart';
import 'package:meer_flutter/presentation/order_details/bloc/order_details_bloc.dart';
import 'package:meer_flutter/presentation/seller_orders/bloc/seller_orders_bloc.dart';
import 'package:meer_flutter/repository/order_repository.dart';

void main() {
  test(
    'customer cancellation failure clears its ID and preserves the order',
    () async {
      final order = _presentation(isSellerView: false);
      final bloc = CustomerOrdersBloc(_FailingOrderRepository(order));
      final initial = bloc.stream.firstWhere(
        (state) => state is CustomerOrdersLoaded,
      );

      bloc.add(const CustomerOrdersEvent.loadRequested());
      await initial;

      final failed = bloc.stream.firstWhere(
        (state) =>
            state is CustomerOrdersLoaded &&
            !state.cancellingOrderIds.contains(order.order.id) &&
            state.message != null,
      );
      bloc.add(
        CustomerOrdersEvent.cancelRequested(orderId: order.order.id!),
      );
      final failedState = await failed as CustomerOrdersLoaded;

      expect(failedState.orders, [order]);
      expect(failedState.cancellingOrderIds, isEmpty);
      expect(failedState.message, 'لا يمكن تغيير حالة الطلب في وضعه الحالي.');
      await bloc.close();
    },
  );

  test('seller action failure clears its ID and preserves the order', () async {
    final order = _presentation(isSellerView: true);
    final bloc = SellerOrdersBloc(_FailingOrderRepository(order));
    final initial = bloc.stream.firstWhere(
      (state) => state is SellerOrdersLoaded,
    );

    bloc.add(const SellerOrdersEvent.loadRequested());
    await initial;

    final failed = bloc.stream.firstWhere(
      (state) =>
          state is SellerOrdersLoaded &&
          !state.updatingOrderIds.contains(order.order.id) &&
          state.message != null,
    );
    bloc.add(SellerOrdersEvent.acceptRequested(orderId: order.order.id!));
    final failedState = await failed as SellerOrdersLoaded;

    expect(failedState.orders, [order]);
    expect(failedState.updatingOrderIds, isEmpty);
    expect(failedState.message, 'لا يمكن تغيير حالة الطلب في وضعه الحالي.');
    await bloc.close();
  });

  test(
    'order-details action failure resets updating and preserves details',
    () async {
      final order = _presentation(isSellerView: false);
      final bloc = OrderDetailsBloc(_FailingOrderRepository(order));
      final initial = bloc.stream.firstWhere(
        (state) => state is OrderDetailsLoaded,
      );

      bloc.add(
        OrderDetailsEvent.loadRequested(
          orderId: order.order.id!,
          isSellerView: false,
        ),
      );
      await initial;

      final failed = bloc.stream.firstWhere(
        (state) => state is OrderDetailsLoaded && state.message != null,
      );
      bloc.add(const OrderDetailsEvent.cancelRequested());
      final failedState = await failed as OrderDetailsLoaded;

      expect(failedState.presentation, same(order));
      expect(failedState.isUpdating, isFalse);
      expect(failedState.message, 'لا يمكن تغيير حالة الطلب في وضعه الحالي.');
      await bloc.close();
    },
  );
}

class _FailingOrderRepository extends OrderRepository {
  _FailingOrderRepository(this.order);

  final OrderPresentation order;

  static const _failure = ServerFailure(
    'لا يمكن تغيير حالة الطلب في وضعه الحالي.',
    code: 'ORDER_INVALID_TRANSITION',
  );

  @override
  Future<Either<Failure, List<OrderPresentation>>> getMyCustomerOrders() async {
    return Right([order]);
  }

  @override
  Future<Either<Failure, List<OrderPresentation>>> getMySellerOrders() async {
    return Right([order]);
  }

  @override
  Future<Either<Failure, OrderPresentation>> getMyOrderDetails(
    int orderId, {
    required bool isSellerView,
  }) async {
    return Right(order);
  }

  @override
  Future<Either<Failure, bool>> cancelMyOrder(int orderId) async {
    return const Left(_failure);
  }

  @override
  Future<Either<Failure, bool>> acceptMyOrder(int orderId) async {
    return const Left(_failure);
  }
}

OrderPresentation _presentation({required bool isSellerView}) {
  return OrderPresentation(
    order: OrderInfo(
      id: 41,
      customerId: 7,
      sellerId: 9,
      status: 'pending',
      totalAmount: 25,
      createdAt: DateTime.utc(2026, 1, 1),
    ),
    counterpartyName: 'أسرة تجريبية',
    isSellerView: isSellerView,
  );
}
