import 'dart:async';

import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/repository/chat_repository.dart';

class FakeChatApi implements ChatApi {
  Future<List<ConversationPresentation>> Function(int limit, int offset)?
  getMyConversationsHandler;
  Future<OrderConversation> Function(int orderId)? getMyConversationHandler;
  Future<List<ChatMessage>> Function(
    int orderId,
    int limit,
    DateTime? cursorCreatedAt,
    int? cursorMessageId,
  )?
  getMessagesHandler;
  Future<List<ChatMessage>> Function(
    int orderId,
    int limit,
    DateTime? afterCreatedAt,
    int? afterMessageId,
  )?
  getMessagesAfterHandler;
  Future<ChatMessage> Function(int orderId, String message)? sendMessageHandler;
  Future<int> Function(int orderId)? markMessagesAsReadHandler;
  Stream<ChatStreamEvent> Function(int orderId)? watchConversationHandler;

  final conversationRequests = <(int limit, int offset)>[];
  final conversationIdsRequested = <int>[];
  final messageRequests =
      <
        (
          int orderId,
          int limit,
          DateTime? cursorCreatedAt,
          int? cursorMessageId,
        )
      >[];
  final messagesAfterRequests =
      <
        (
          int orderId,
          int limit,
          DateTime? afterCreatedAt,
          int? afterMessageId,
        )
      >[];
  final sentMessages = <(int orderId, String message)>[];
  final readRequests = <int>[];
  final watchedConversationIds = <int>[];

  @override
  Future<List<ConversationPresentation>> getMyConversations({
    required int limit,
    required int offset,
  }) {
    conversationRequests.add((limit, offset));
    return getMyConversationsHandler?.call(limit, offset) ??
        Future.value(const []);
  }

  @override
  Future<OrderConversation> getMyConversation(int orderId) {
    conversationIdsRequested.add(orderId);
    final handler = getMyConversationHandler;
    if (handler == null) {
      return Future.error(StateError('No conversation configured.'));
    }
    return handler(orderId);
  }

  @override
  Future<List<ChatMessage>> getMessages(
    int orderId, {
    required int limit,
    required DateTime? cursorCreatedAt,
    required int? cursorMessageId,
  }) {
    messageRequests.add((orderId, limit, cursorCreatedAt, cursorMessageId));
    return getMessagesHandler?.call(
          orderId,
          limit,
          cursorCreatedAt,
          cursorMessageId,
        ) ??
        Future.value(const []);
  }

  @override
  Future<List<ChatMessage>> getMessagesAfter(
    int orderId, {
    required int limit,
    DateTime? afterCreatedAt,
    int? afterMessageId,
  }) {
    messagesAfterRequests.add((
      orderId,
      limit,
      afterCreatedAt,
      afterMessageId,
    ));

    return getMessagesAfterHandler?.call(
          orderId,
          limit,
          afterCreatedAt,
          afterMessageId,
        ) ??
        Future.value(const []);
  }

  @override
  Future<ChatMessage> sendMessage(int orderId, String message) {
    sentMessages.add((orderId, message));
    final handler = sendMessageHandler;
    if (handler == null) {
      return Future.error(StateError('No message configured.'));
    }
    return handler(orderId, message);
  }

  @override
  Future<int> markMessagesAsRead(int orderId) {
    readRequests.add(orderId);
    return markMessagesAsReadHandler?.call(orderId) ?? Future.value(0);
  }

  @override
  Stream<ChatStreamEvent> watchConversation(int orderId) {
    watchedConversationIds.add(orderId);
    return watchConversationHandler?.call(orderId) ??
        const Stream<ChatStreamEvent>.empty();
  }
}

ConversationPresentation makeConversationPresentation({
  required int orderId,
  int? conversationId,
  String status = 'open',
  int unreadCount = 0,
}) {
  final createdAt = DateTime.utc(2026, 1, 1);
  return ConversationPresentation(
    conversation: OrderConversation(
      id: conversationId ?? orderId,
      orderId: orderId,
      status: status,
      createdAt: createdAt,
    ),
    order: OrderInfo(
      id: orderId,
      customerId: 10,
      sellerId: 20,
      status: 'pending',
      totalAmount: 25,
      createdAt: createdAt,
    ),
    otherParticipantName: 'مشارك تجريبي',
    unreadCount: unreadCount,
  );
}

ChatMessage makeChatMessage({
  required int id,
  required String message,
  int conversationId = 1,
  int senderId = 10,
  DateTime? createdAt,
  DateTime? readAt,
}) {
  return ChatMessage(
    id: id,
    conversationId: conversationId,
    senderId: senderId,
    message: message,
    createdAt: createdAt ?? DateTime.utc(2026, 1, 1).add(Duration(seconds: id)),
    readAt: readAt,
  );
}

Future<S> waitForState<S>(
  Stream<S> states,
  bool Function(S state) predicate,
) {
  return states.firstWhere(predicate).timeout(const Duration(seconds: 2));
}
