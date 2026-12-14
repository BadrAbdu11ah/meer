import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/services/order_creation_service.dart';
import 'package:meer_server/src/services/order_query_service.dart';
import 'package:meer_server/src/services/order_status_service.dart';
import 'package:meer_server/src/services/order_stream_service.dart';
import 'package:serverpod/serverpod.dart';

class OrderEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  final OrderCreationService _creationService = OrderCreationService();
  final OrderQueryService _queryService = OrderQueryService();
  final OrderStatusService _statusService = OrderStatusService();
  final OrderStreamService _streamService = OrderStreamService();

  Future<OrderInfo> createOrder(
    Session session,
    List<OrderItemRequest> requestedItems,
    String? deliveryAddress,
    double? deliveryLatitude,
    double? deliveryLongitude,
    String fulfillmentMethod,
  ) {
    return _creationService.createOrder(
      session,
      requestedItems,
      deliveryAddress,
      deliveryLatitude,
      deliveryLongitude,
      fulfillmentMethod,
    );
  }

  Future<List<OrderPresentation>> getMyCustomerOrders(
    Session session,
  ) {
    return _queryService.getMyCustomerOrders(session);
  }

  Future<bool> cancelMyOrder(
    Session session,
    int orderId,
  ) {
    return _statusService.cancelMyOrder(session, orderId);
  }

  Future<List<OrderPresentation>> getMySellerOrders(
    Session session,
  ) {
    return _queryService.getMySellerOrders(session);
  }

  Future<OrderPresentation> getMyOrderDetails(
    Session session,
    int orderId,
    bool isSellerView,
  ) {
    return _queryService.getMyOrderDetails(
      session,
      orderId,
      isSellerView,
    );
  }

  Future<bool> acceptMyOrder(
    Session session,
    int orderId,
  ) {
    return _statusService.acceptMyOrder(session, orderId);
  }

  Future<bool> rejectMyOrder(
    Session session,
    int orderId,
  ) {
    return _statusService.rejectMyOrder(session, orderId);
  }

  Future<bool> markMyOrderReady(
    Session session,
    int orderId,
  ) {
    return _statusService.markMyOrderReady(session, orderId);
  }

  Future<bool> markMyOrderCompleted(
    Session session,
    int orderId,
  ) {
    return _statusService.markMyOrderCompleted(session, orderId);
  }

  Stream<OrderStreamEvent> watchMyOrderUpdates(Session session) {
    return _streamService.watchMyOrderUpdates(session);
  }
}
