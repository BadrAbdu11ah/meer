import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/services/chat_access_service.dart';
import 'package:meer_server/src/services/chat_stream_service.dart';
import 'package:serverpod/serverpod.dart';

class ChatMessageService {
  static const maxMessageLength = 2000;

  final ChatAccessService _accessService = ChatAccessService();

  Future<List<ChatMessage>> getMessages(
    Session session,
    int orderId, {
    int limit = 30,
    DateTime? cursorCreatedAt,
    int? cursorMessageId,
  }) async {
    if (limit < 1 || limit > 200) {
      throw FormatException('حد الصفحة يجب أن يكون بين 1 و 200.');
    }
    if ((cursorCreatedAt == null) != (cursorMessageId == null)) {
      throw FormatException('يجب تحديد تاريخ الرسالة ومعرّفها معًا.');
    }

    final profile = await _accessService.getCurrentProfile(session);
    await _accessService.getAuthorizedOrder(
      session,
      profile,
      orderId,
      lock: false,
    );
    final conversation = await _accessService.getConversationForOrder(
      session,
      orderId,
    );
    if (conversation == null) {
      throw Exception('لم يتم العثور على محادثة هذا الطلب.');
    }

    final conversationId = conversation.id!;
    final page = cursorCreatedAt == null
        ? await ChatMessage.db.find(
            session,
            where: (m) => m.conversationId.equals(conversationId),
            orderByList: (m) => [m.createdAt.desc(), m.id.desc()],
            limit: limit,
          )
        : await ChatMessage.db.find(
            session,
            where: (m) =>
                m.conversationId.equals(conversationId) &
                ((m.createdAt < cursorCreatedAt) |
                    (m.createdAt.equals(cursorCreatedAt) &
                        (m.id < cursorMessageId!))),
            orderByList: (m) => [m.createdAt.desc(), m.id.desc()],
            limit: limit,
          );

    return page.reversed.toList();
  }

  Future<ChatMessage> sendMessage(
    Session session,
    int orderId,
    String message,
  ) async {
    final profile = await _accessService.getCurrentProfile(session);
    final normalized = message.trim();
    if (normalized.isEmpty) {
      throw FormatException('لا يمكن إرسال رسالة فارغة.');
    }
    if (normalized.length > maxMessageLength) {
      throw FormatException('يجب ألا تتجاوز الرسالة 2000 حرف.');
    }

    ChatMessage? sentMessage;
    var deadlineReached = false;
    DateTime? closedAt;
    int? closedConversationId;

    await session.db.transaction((transaction) async {
      final order = await _accessService.getAuthorizedOrder(
        session,
        profile,
        orderId,
        lock: true,
        transaction: transaction,
      );

      final conversation = await _accessService.getConversationForOrder(
        session,
        order.id!,
        lock: true,
        transaction: transaction,
      );
      if (conversation == null) {
        throw Exception('لم يتم العثور على محادثة هذا الطلب.');
      }

      final now = DateTime.now().toUtc();
      if (conversation.status == 'closed') {
        return;
      }

      if (conversation.closeAt != null &&
          !now.isBefore(conversation.closeAt!)) {
        conversation.status = 'closed';
        conversation.closedAt = now;
        await OrderConversation.db.updateRow(
          session,
          conversation,
          transaction: transaction,
        );
        deadlineReached = true;
        closedAt = now;
        closedConversationId = conversation.id;
        return;
      }

      sentMessage = await ChatMessage.db.insertRow(
        session,
        ChatMessage(
          conversationId: conversation.id!,
          senderId: profile.id!,
          message: normalized,
          createdAt: now,
        ),
        transaction: transaction,
      );

      conversation.lastMessageAt = now;
      await OrderConversation.db.updateRow(
        session,
        conversation,
        transaction: transaction,
      );
    });

    if (deadlineReached && closedAt != null) {
      await ChatStreamService().publishClosed(
        session,
        closedConversationId!,
        closedAt!,
      );
    }

    if (deadlineReached) {
      throw Exception('تم إغلاق المحادثة بعد انتهاء مهلة الطلب.');
    }
    if (sentMessage == null) {
      throw Exception('المحادثة مغلقة ولا يمكن إرسال رسائل جديدة.');
    }

    await ChatStreamService().publishMessage(
      session,
      sentMessage!.conversationId,
      sentMessage!,
    );
    return sentMessage!;
  }

  Stream<ChatStreamEvent> watchConversation(
    Session session,
    int orderId,
  ) async* {
    final profile = await _accessService.getCurrentProfile(session);
    await _accessService.getAuthorizedOrder(
      session,
      profile,
      orderId,
      lock: false,
    );

    final conversation = await _accessService.getConversationForOrder(
      session,
      orderId,
    );
    if (conversation == null || conversation.id == null) {
      throw Exception('لم يتم العثور على محادثة هذا الطلب.');
    }

    if (conversation.status == 'closed') {
      yield ChatStreamEvent(
        type: 'closed',
        conversationId: conversation.id!,
        closedAt: conversation.closedAt,
      );
      return;
    }

    final eventStream = session.messages.createStream<ChatStreamEvent>(
      ChatStreamService.channelForConversation(conversation.id!),
    );

    final currentConversation = await _accessService.getConversationForOrder(
      session,
      orderId,
    );
    if (currentConversation?.status == 'closed') {
      yield ChatStreamEvent(
        type: 'closed',
        conversationId: conversation.id!,
        closedAt: currentConversation!.closedAt,
      );
      return;
    }

    await for (final event in eventStream) {
      if (event.conversationId != conversation.id) continue;
      yield event;
      if (event.type == 'closed') return;
    }
  }

  Future<int> markMessagesAsRead(
    Session session,
    int orderId,
  ) async {
    final profile = await _accessService.getCurrentProfile(session);

    var updatedCount = 0;
    await session.db.transaction((transaction) async {
      await _accessService.getAuthorizedOrder(
        session,
        profile,
        orderId,
        lock: false,
        transaction: transaction,
      );
      final conversation = await _accessService.getConversationForOrder(
        session,
        orderId,
        lock: false,
        transaction: transaction,
      );
      if (conversation == null) {
        throw Exception('لم يتم العثور على محادثة هذا الطلب.');
      }

      final unread = await ChatMessage.db.find(
        session,
        where: (m) =>
            m.conversationId.equals(conversation.id!) &
            m.senderId.notEquals(profile.id!) &
            m.readAt.equals(null),
        transaction: transaction,
      );

      if (unread.isEmpty) return;

      final now = DateTime.now().toUtc();
      for (final message in unread) {
        message.readAt = now;
      }
      await ChatMessage.db.update(
        session,
        unread,
        transaction: transaction,
      );
      updatedCount = unread.length;
    });

    return updatedCount;
  }
}
