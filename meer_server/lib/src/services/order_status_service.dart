import 'package:meer_server/src/future_calls/conversation_closure_future_call.dart';
import 'package:meer_server/src/errors/order_errors.dart';
import 'package:meer_server/src/errors/seller_errors.dart';
import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/generated/serverpod.dart';
import 'package:meer_server/src/services/chat_stream_service.dart';
import 'package:meer_server/src/services/order_access_service.dart';
import 'package:meer_server/src/services/order_notification_service.dart';
import 'package:meer_server/src/services/order_stream_service.dart';

class OrderStatusService {
  final OrderAccessService _accessService = OrderAccessService();

  Future<bool> cancelMyOrder(
    Session session,
    int orderId,
  ) async {
    final customer = await _accessService.getCurrentProfile(session);
    (int, DateTime)? closureEvent;
    OrderInfo? cancelledOrder;

    await session.db.transaction(
      (transaction) async {
        final order = await OrderInfo.db.findById(
          session,
          orderId,
          lockMode: LockMode.forUpdate,
          transaction: transaction,
        );

        if (order == null) {
          throw OrderErrors.notFound();
        }

        if (order.customerId != customer.id) {
          throw OrderErrors.notFound();
        }

        if (order.status != 'pending') {
          throw OrderErrors.invalidTransition();
        }

        order.status = 'cancelled';

        await OrderInfo.db.updateRow(
          session,
          order,
          transaction: transaction,
        );
        cancelledOrder = order;

        closureEvent = await _closeConversationImmediately(
          session,
          order.id!,
          transaction: transaction,
        );

        await OrderNotificationService().enqueueOrderCancelledForSeller(
          session,
          order,
          transaction: transaction,
        );
      },
      settings: TransactionSettings(
        isolationLevel: IsolationLevel.readCommitted,
      ),
    );

    final event = closureEvent;
    if (event != null) {
      await ChatStreamService().publishClosed(
        session,
        event.$1,
        event.$2,
      );
    }

    if (cancelledOrder != null) {
      await OrderStreamService().publishOrderStatusChanged(
        session,
        cancelledOrder!,
      );
    }

    return true;
  }

  Future<bool> acceptMyOrder(
    Session session,
    int orderId,
  ) {
    return _changeMyOrderStatus(
      session,
      orderId,
      expectedStatus: 'pending',
      newStatus: 'preparing',
    );
  }

  Future<bool> rejectMyOrder(
    Session session,
    int orderId,
  ) {
    return _changeMyOrderStatus(
      session,
      orderId,
      expectedStatus: 'pending',
      newStatus: 'cancelled',
    );
  }

  Future<bool> markMyOrderReady(
    Session session,
    int orderId,
  ) {
    return _changeMyOrderStatus(
      session,
      orderId,
      expectedStatus: 'preparing',
      newStatus: 'ready',
    );
  }

  Future<bool> markMyOrderCompleted(
    Session session,
    int orderId,
  ) {
    return _changeMyOrderStatus(
      session,
      orderId,
      expectedStatus: 'ready',
      newStatus: 'completed',
    );
  }

  Future<bool> _changeMyOrderStatus(
    Session session,
    int orderId, {
    required String expectedStatus,
    required String newStatus,
  }) async {
    final seller = await _accessService.getCurrentProfile(session);
    (int, DateTime)? closureEvent;
    var statusChanged = false;

    if (!seller.isSeller) {
      throw SellerErrors.permissionRequiredForOrders();
    }

    final updatedOrder = await session.db.transaction(
      (transaction) async {
        final order = await OrderInfo.db.findById(
          session,
          orderId,
          lockMode: LockMode.forUpdate,
          transaction: transaction,
        );

        if (order == null) {
          throw OrderErrors.notFound();
        }

        if (order.sellerId != seller.id) {
          throw OrderErrors.notFound();
        }

        if (order.status != expectedStatus) {
          if (expectedStatus == 'ready' &&
              newStatus == 'completed' &&
              order.status == 'completed') {
            return order;
          }
          throw OrderErrors.invalidTransition();
        }

        if (newStatus == 'preparing' && order.fulfillmentMethod == 'pickup') {
          final currentSeller = await MeerUserProfile.db.findById(
            session,
            seller.id!,
            transaction: transaction,
          );

          final pickupAddress = currentSeller?.storeAddress?.trim();

          if (currentSeller == null ||
              !currentSeller.isSeller ||
              pickupAddress == null ||
              pickupAddress.isEmpty) {
            throw SellerErrors.pickupAddressMissingForAcceptance();
          }

          order.pickupAddress = pickupAddress;
        }

        order.status = newStatus;

        await OrderInfo.db.updateRow(
          session,
          order,
          transaction: transaction,
        );
        statusChanged = true;

        if (newStatus == 'cancelled') {
          closureEvent = await _closeConversationImmediately(
            session,
            order.id!,
            transaction: transaction,
          );
        } else if (newStatus == 'completed') {
          await _scheduleCompletionGracePeriod(
            session,
            order.id!,
            transaction: transaction,
          );
        }

        await _enqueueStatusNotification(
          session,
          order,
          newStatus: newStatus,
          transaction: transaction,
        );

        return order;
      },
      settings: TransactionSettings(
        isolationLevel: IsolationLevel.readCommitted,
      ),
    );

    final statusEvent = closureEvent;
    if (statusEvent != null) {
      await ChatStreamService().publishClosed(
        session,
        statusEvent.$1,
        statusEvent.$2,
      );
    }

    if (statusChanged) {
      await OrderStreamService().publishOrderStatusChanged(
        session,
        updatedOrder,
      );
    }

    if (newStatus == 'completed') {
      await _ensureConversationClosureScheduled(session, updatedOrder.id!);
    }

    return true;
  }

  Future<(int, DateTime)?> _closeConversationImmediately(
    Session session,
    int orderId, {
    required Transaction transaction,
  }) async {
    final conversation = await OrderConversation.db.findFirstRow(
      session,
      where: (c) => c.orderId.equals(orderId),
      lockMode: LockMode.forUpdate,
      transaction: transaction,
    );

    if (conversation == null || conversation.status == 'closed') {
      return null;
    }

    final now = DateTime.now().toUtc();
    conversation.status = 'closed';
    conversation.closedAt = now;
    conversation.closeAt ??= now;
    await OrderConversation.db.updateRow(
      session,
      conversation,
      transaction: transaction,
    );
    return (conversation.id!, now);
  }

  Future<void> _scheduleCompletionGracePeriod(
    Session session,
    int orderId, {
    required Transaction transaction,
  }) async {
    final conversation = await OrderConversation.db.findFirstRow(
      session,
      where: (c) => c.orderId.equals(orderId),
      lockMode: LockMode.forUpdate,
      transaction: transaction,
    );

    if (conversation == null || conversation.status == 'closed') {
      return;
    }

    if (conversation.closeAt == null) {
      final now = DateTime.now().toUtc();
      conversation.closeAt = now.add(const Duration(hours: 24));
      await OrderConversation.db.updateRow(
        session,
        conversation,
        transaction: transaction,
      );
    }
  }

  Future<void> _ensureConversationClosureScheduled(
    Session session,
    int orderId,
  ) async {
    await session.db.transaction((transaction) async {
      final conversation = await OrderConversation.db.findFirstRow(
        session,
        where: (c) => c.orderId.equals(orderId),
        lockMode: LockMode.forUpdate,
        transaction: transaction,
      );

      if (conversation == null ||
          conversation.status != 'open' ||
          conversation.closeAt == null) {
        return;
      }

      final identifier =
          ConversationClosureFutureCall.identifierForConversation(
            conversation.id!,
          );
      final scheduledCalls = await session.db.unsafeQuery(
        'SELECT id FROM "serverpod_future_call" '
        'WHERE "identifier" = @identifier LIMIT 1',
        parameters: QueryParameters.named({'identifier': identifier}),
        transaction: transaction,
      );
      if (scheduledCalls.isNotEmpty) return;

      await session.serverpod.futureCalls
          .callAtTime(
            conversation.closeAt!,
            identifier: identifier,
          )
          .conversationClosure
          .closeConversation(conversation.id!);
    });
  }

  Future<void> _enqueueStatusNotification(
    Session session,
    OrderInfo order, {
    required String newStatus,
    required Transaction transaction,
  }) async {
    final notificationService = OrderNotificationService();

    if (newStatus == 'preparing') {
      await notificationService.enqueueOrderAcceptedForCustomer(
        session,
        order,
        transaction: transaction,
      );
    } else if (newStatus == 'cancelled') {
      await notificationService.enqueueOrderRejectedForCustomer(
        session,
        order,
        transaction: transaction,
      );
    } else if (newStatus == 'ready') {
      await notificationService.enqueueOrderReadyForCustomer(
        session,
        order,
        transaction: transaction,
      );
    }
  }
}
