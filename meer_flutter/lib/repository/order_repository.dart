import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/error/error_mapper.dart';

class OrderRepository {
  OrderRepository({
    Future<OrderInfo> Function(
      List<OrderItemRequest> items,
      String? deliveryAddress,
      double? deliveryLatitude,
      double? deliveryLongitude,
      String fulfillmentMethod,
    )?
    createOrderCall,
    Stream<OrderStreamEvent> Function()? watchMyOrderUpdatesCall,
  }) : _createOrderCall = createOrderCall ?? _createOrderOnServer,
       _watchMyOrderUpdatesCall =
           watchMyOrderUpdatesCall ?? _watchMyOrderUpdatesOnServer;

  final Future<OrderInfo> Function(
    List<OrderItemRequest> items,
    String? deliveryAddress,
    double? deliveryLatitude,
    double? deliveryLongitude,
    String fulfillmentMethod,
  )
  _createOrderCall;

  final Stream<OrderStreamEvent> Function() _watchMyOrderUpdatesCall;

  static Future<OrderInfo> _createOrderOnServer(
    List<OrderItemRequest> items,
    String? deliveryAddress,
    double? deliveryLatitude,
    double? deliveryLongitude,
    String fulfillmentMethod,
  ) {
    return client.order.createOrder(
      items,
      deliveryAddress,
      deliveryLatitude,
      deliveryLongitude,
      fulfillmentMethod,
    );
  }

  static Stream<OrderStreamEvent> _watchMyOrderUpdatesOnServer() {
    return client.order.watchMyOrderUpdates();
  }

  /// الاشتراك في تحديثات الطلبات الفورية للمستخدم الحالي.
  Stream<OrderStreamEvent> watchMyOrderUpdates() {
    try {
      return _watchMyOrderUpdatesCall().transform(
        StreamTransformer<OrderStreamEvent, OrderStreamEvent>.fromHandlers(
          handleError: (error, stackTrace, sink) {
            sink.addError(
              mapErrorToFailure(
                error,
                fallbackMessage: 'انقطع الاتصال بتحديثات الطلبات.',
                stackTrace: stackTrace,
              ),
              stackTrace,
            );
          },
        ),
      );
    } catch (error, stackTrace) {
      return Stream<OrderStreamEvent>.error(
        mapErrorToFailure(
          error,
          fallbackMessage: 'انقطع الاتصال بتحديثات الطلبات.',
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// إنشاء طلب جديد للمشتري الحالي.
  Future<Either<Failure, OrderInfo>> createOrder({
    required List<OrderItemRequest> items,
    required String fulfillmentMethod,
    String? deliveryAddress,
    double? deliveryLatitude,
    double? deliveryLongitude,
  }) async {
    try {
      final isDelivery = fulfillmentMethod == 'delivery';

      final order = await _createOrderCall(
        items,
        isDelivery ? deliveryAddress : null,
        isDelivery ? deliveryLatitude : null,
        isDelivery ? deliveryLongitude : null,
        fulfillmentMethod,
      );

      return Right(order);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذر إنشاء الطلب. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// جلب طلبات المشتري الحالي.
  Future<Either<Failure, List<OrderPresentation>>> getMyCustomerOrders() async {
    try {
      final orders = await client.order.getMyCustomerOrders();

      return Right(orders);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذر تحميل طلباتك. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// جلب الطلبات الواردة للبائع الحالي.
  Future<Either<Failure, List<OrderPresentation>>> getMySellerOrders() async {
    try {
      final orders = await client.order.getMySellerOrders();

      return Right(orders);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذر تحميل الطلبات الواردة. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// جلب تفاصيل طلب واحد وفق منظور العميل أو البائع.
  Future<Either<Failure, OrderPresentation>> getMyOrderDetails(
    int orderId, {
    required bool isSellerView,
  }) async {
    try {
      final presentation = await client.order.getMyOrderDetails(
        orderId,
        isSellerView,
      );

      return Right(presentation);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذر تحميل تفاصيل الطلب. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// إلغاء طلب المشتري الحالي.
  Future<Either<Failure, bool>> cancelMyOrder(
    int orderId,
  ) async {
    return _executeOrderAction(
      action: () => client.order.cancelMyOrder(orderId),
      failureMessage: 'تعذر إلغاء الطلب.',
    );
  }

  /// تأكيد تسليم الطلب للمشتري.
  Future<Either<Failure, bool>> markMyOrderCompleted(
    int orderId,
  ) async {
    return _executeOrderAction(
      action: () => client.order.markMyOrderCompleted(orderId),
      failureMessage: 'تعذر تأكيد تسليم الطلب.',
    );
  }

  /// قبول الطلب.
  Future<Either<Failure, bool>> acceptMyOrder(
    int orderId,
  ) async {
    return _executeOrderAction(
      action: () => client.order.acceptMyOrder(orderId),
      failureMessage: 'تعذر قبول الطلب.',
    );
  }

  /// رفض الطلب.
  Future<Either<Failure, bool>> rejectMyOrder(
    int orderId,
  ) async {
    return _executeOrderAction(
      action: () => client.order.rejectMyOrder(orderId),
      failureMessage: 'تعذر رفض الطلب.',
    );
  }

  /// تأكيد جاهزية الطلب.
  Future<Either<Failure, bool>> markMyOrderReady(
    int orderId,
  ) async {
    return _executeOrderAction(
      action: () => client.order.markMyOrderReady(orderId),
      failureMessage: 'تعذر تحديث حالة الطلب.',
    );
  }

  Future<Either<Failure, bool>> _executeOrderAction({
    required Future<bool> Function() action,
    required String failureMessage,
  }) async {
    try {
      final success = await action();

      if (!success) {
        return Left(
          ServerFailure(
            'لم يتم تحديث الطلب. ربما تغيرت حالته بالفعل.',
          ),
        );
      }

      return const Right(true);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: '$failureMessage حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }
}
