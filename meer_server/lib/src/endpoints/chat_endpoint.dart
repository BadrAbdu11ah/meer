import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/services/chat_conversation_service.dart';
import 'package:meer_server/src/services/chat_message_service.dart';
import 'package:serverpod/serverpod.dart';

class ChatEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  static const maxMessageLength = ChatMessageService.maxMessageLength;

  final ChatConversationService _conversationService =
      ChatConversationService();
  final ChatMessageService _messageService = ChatMessageService();

  Future<List<ConversationPresentation>> getMyConversations(
    Session session, {
    int limit = 20,
    int offset = 0,
  }) {
    return _conversationService.getMyConversations(
      session,
      limit: limit,
      offset: offset,
    );
  }

  Future<OrderConversation> getMyConversation(
    Session session,
    int orderId,
  ) {
    return _conversationService.getMyConversation(session, orderId);
  }

  Future<List<ChatMessage>> getMessages(
    Session session,
    int orderId, {
    int limit = 30,
    DateTime? cursorCreatedAt,
    int? cursorMessageId,
  }) {
    return _messageService.getMessages(
      session,
      orderId,
      limit: limit,
      cursorCreatedAt: cursorCreatedAt,
      cursorMessageId: cursorMessageId,
    );
  }

  Future<List<ChatMessage>> getMessagesAfter(
    Session session,
    int orderId, {
    int limit = 30,
    DateTime? afterCreatedAt,
    int? afterMessageId,
  }) {
    return _messageService.getMessagesAfter(
      session,
      orderId,
      limit: limit,
      afterCreatedAt: afterCreatedAt,
      afterMessageId: afterMessageId,
    );
  }

  Future<ChatMessage> sendMessage(
    Session session,
    int orderId,
    String message,
  ) {
    return _messageService.sendMessage(session, orderId, message);
  }

  Stream<ChatStreamEvent> watchConversation(
    Session session,
    int orderId,
  ) {
    return _messageService.watchConversation(session, orderId);
  }

  Future<int> markMessagesAsRead(
    Session session,
    int orderId,
  ) {
    return _messageService.markMessagesAsRead(session, orderId);
  }
}
