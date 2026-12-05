import 'package:meer_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

class ChatStreamService {
  static String channelForConversation(int conversationId) =>
      'meer.conversation.$conversationId';

  Future<bool> publishMessage(
    Session session,
    int conversationId,
    ChatMessage message,
  ) async {
    try {
      final published = await session.messages.postMessage(
        channelForConversation(conversationId),
        ChatStreamEvent(
          type: 'message',
          conversationId: conversationId,
          message: message,
        ),
        scope: MessageScope.auto,
      );
      if (!published) {
        session.log(
          'Failed to publish chat message event for conversation '
          '$conversationId (message ID: ${message.id}).',
          level: LogLevel.error,
        );
      }
      return published;
    } catch (error, stackTrace) {
      session.log(
        'Failed to broadcast chat message ${message.id} '
        'for conversation $conversationId',
        level: LogLevel.error,
        exception: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  Future<bool> publishClosed(
    Session session,
    int conversationId,
    DateTime closedAt,
  ) async {
    try {
      final published = await session.messages.postMessage(
        channelForConversation(conversationId),
        ChatStreamEvent(
          type: 'closed',
          conversationId: conversationId,
          closedAt: closedAt,
        ),
        scope: MessageScope.auto,
      );
      if (!published) {
        session.log(
          'Failed to publish chat closed event for conversation '
          '$conversationId.',
          level: LogLevel.error,
        );
      }
      return published;
    } catch (error, stackTrace) {
      session.log(
        'Failed to broadcast closure for conversation $conversationId',
        level: LogLevel.error,
        exception: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }
}
