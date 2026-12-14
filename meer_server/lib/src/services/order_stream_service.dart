import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/services/order_access_service.dart';
import 'package:serverpod/serverpod.dart';

class OrderStreamService {
  final OrderAccessService _accessService = OrderAccessService();

  static String channelForProfile(int profileId) =>
      'meer.orders.profile.$profileId';

  Stream<OrderStreamEvent> watchMyOrderUpdates(Session session) async* {
    final profile = await _accessService.getCurrentProfile(session);
    final channel = channelForProfile(profile.id!);
    final eventStream = session.messages.createStream<OrderStreamEvent>(
      channel,
    );

    await for (final event in eventStream) {
      yield event;
    }
  }

  Future<void> publishOrderCreated(
    Session session,
    OrderInfo order,
  ) {
    return _publishOrderParticipants(
      session,
      type: 'created',
      order: order,
      updatedAt: order.createdAt,
    );
  }

  Future<void> publishOrderStatusChanged(
    Session session,
    OrderInfo order, {
    DateTime? updatedAt,
  }) {
    return _publishOrderParticipants(
      session,
      type: 'status_changed',
      order: order,
      updatedAt: updatedAt,
    );
  }

  Future<void> _publishOrderParticipants(
    Session session, {
    required String type,
    required OrderInfo order,
    DateTime? updatedAt,
  }) async {
    final orderId = order.id;
    if (orderId == null) return;

    final event = OrderStreamEvent(
      type: type,
      orderId: orderId,
      status: order.status,
      updatedAt: updatedAt ?? DateTime.now().toUtc(),
    );

    final participantIds = <int>{order.customerId, order.sellerId};
    for (final profileId in participantIds) {
      await _publishToProfile(session, profileId, event);
    }
  }

  Future<bool> _publishToProfile(
    Session session,
    int profileId,
    OrderStreamEvent event,
  ) async {
    try {
      final published = await session.messages.postMessage(
        channelForProfile(profileId),
        event,
        scope: MessageScope.auto,
      );
      if (!published) {
        session.log(
          'Failed to publish order ${event.type} event for order '
          '${event.orderId} to profile $profileId.',
          level: LogLevel.error,
        );
      }
      return published;
    } catch (error, stackTrace) {
      session.log(
        'Failed to broadcast order ${event.type} event for order '
        '${event.orderId} to profile $profileId.',
        level: LogLevel.error,
        exception: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }
}
