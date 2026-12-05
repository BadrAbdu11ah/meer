import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/services/chat_stream_service.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

class ChatEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  static const maxMessageLength = 2000;

  Future<MeerUserProfile> _getCurrentProfile(Session session) async {
    final authUserId = session.authenticated?.authUserId;
    if (authUserId == null) {
      throw Exception('يجب تسجيل الدخول أولاً.');
    }

    final profile = await MeerUserProfile.db.findFirstRow(
      session,
      where: (p) => p.authUserId.equals(authUserId),
    );

    if (profile == null || profile.id == null) {
      throw Exception('لم يتم العثور على ملف المستخدم.');
    }
    return profile;
  }

  Future<OrderInfo> _getAuthorizedOrder(
    Session session,
    MeerUserProfile profile,
    int orderId, {
    required bool lock,
    Transaction? transaction,
  }) async {
    if (orderId <= 0) {
      throw FormatException('رقم الطلب غير صحيح.');
    }

    final order = await OrderInfo.db.findById(
      session,
      orderId,
      lockMode: lock ? LockMode.forUpdate : null,
      transaction: transaction,
    );

    if (order == null) {
      throw Exception('لم يتم العثور على الطلب.');
    }
    if (order.customerId != profile.id && order.sellerId != profile.id) {
      throw Exception('ليست لديك صلاحية الوصول إلى محادثة هذا الطلب.');
    }
    return order;
  }

  Future<OrderConversation?> _getConversationForOrder(
    Session session,
    int orderId, {
    bool lock = false,
    Transaction? transaction,
  }) {
    return OrderConversation.db.findFirstRow(
      session,
      where: (c) => c.orderId.equals(orderId),
      lockMode: lock ? LockMode.forUpdate : null,
      transaction: transaction,
    );
  }

  Future<List<ConversationPresentation>> getMyConversations(
    Session session, {
    int limit = 20,
    int offset = 0,
  }) async {
    if (limit < 1 || limit > 100) {
      throw FormatException('حد الصفحة يجب أن يكون بين 1 و 100.');
    }
    if (offset < 0) {
      throw FormatException('إزاحة الصفحة غير صحيحة.');
    }

    final profile = await _getCurrentProfile(session);
    final page = await session.db.unsafeQuery(
      '''
      WITH conversation_page AS MATERIALIZED (
        SELECT c.id, c."orderId"
        FROM "order_conversation" c
        JOIN "order_info" o ON o.id = c."orderId"
        WHERE o."customerId" = @profileId OR o."sellerId" = @profileId
        ORDER BY COALESCE(c."lastMessageAt", c."createdAt") DESC, c.id DESC
        LIMIT @limit OFFSET @offset
      )
      SELECT
        c.id AS "conversationId",
        c."orderId" AS "orderId",
        COALESCE(unread."unreadCount", 0) AS "unreadCount",
        latest.id AS "latestMessageId",
        latest."senderId" AS "latestSenderId",
        latest.message AS "latestMessage",
        latest."createdAt" AS "latestCreatedAt",
        latest."readAt" AS "latestReadAt"
      FROM conversation_page p
      JOIN "order_conversation" c ON c.id = p.id
      JOIN "order_info" o ON o.id = c."orderId"
      LEFT JOIN LATERAL (
        SELECT m.id, m."senderId", m.message, m."createdAt", m."readAt"
        FROM "chat_message" m
        WHERE m."conversationId" = c.id
        ORDER BY m."createdAt" DESC, m.id DESC
        LIMIT 1
      ) latest ON TRUE
      LEFT JOIN LATERAL (
        SELECT COUNT(*) AS "unreadCount"
        FROM "chat_message" m
        WHERE m."conversationId" = c.id
          AND m."senderId" <> @profileId
          AND m."readAt" IS NULL
      ) unread ON TRUE
      ORDER BY COALESCE(c."lastMessageAt", c."createdAt") DESC, c.id DESC
      ''',
      parameters: QueryParameters.named({
        'profileId': profile.id,
        'limit': limit,
        'offset': offset,
      }),
    );
    if (page.isEmpty) return [];

    final pageRows = page.map((row) => row.toColumnMap()).toList();
    final conversationIds = pageRows
        .map((row) => row['conversationId'] as int)
        .toSet();
    final orderIds = pageRows.map((row) => row['orderId'] as int).toSet();

    final conversations = await OrderConversation.db.find(
      session,
      where: (c) => c.id.inSet(conversationIds),
    );
    final orders = await OrderInfo.db.find(
      session,
      where: (o) => o.id.inSet(orderIds),
    );
    final orderById = {for (final order in orders) order.id!: order};
    final otherProfileIds = <int>{
      for (final order in orders)
        if (order.customerId == profile.id)
          order.sellerId
        else
          order.customerId,
    };
    final profiles = await MeerUserProfile.db.find(
      session,
      where: (p) => p.id.inSet(otherProfileIds),
    );
    final conversationById = {
      for (final conversation in conversations) conversation.id!: conversation,
    };
    final profileById = {
      for (final participant in profiles)
        if (participant.id != null) participant.id!: participant,
    };

    return [
      for (final row in pageRows)
        if (conversationById[row['conversationId']] case final conversation?)
          if (orderById[row['orderId']] case final order?)
            _toConversationPresentation(
              profile: profile,
              conversation: conversation,
              order: order,
              otherProfile:
                  profileById[order.customerId == profile.id
                      ? order.sellerId
                      : order.customerId],
              latestMessage: row['latestMessageId'] == null
                  ? null
                  : ChatMessage(
                      id: row['latestMessageId'] as int,
                      conversationId: row['conversationId'] as int,
                      senderId: row['latestSenderId'] as int,
                      message: row['latestMessage'] as String,
                      createdAt: row['latestCreatedAt'] as DateTime,
                      readAt: row['latestReadAt'] as DateTime?,
                    ),
              unreadCount: (row['unreadCount'] as num).toInt(),
            ),
    ];
  }

  ConversationPresentation _toConversationPresentation({
    required MeerUserProfile profile,
    required OrderConversation conversation,
    required OrderInfo order,
    required MeerUserProfile? otherProfile,
    required ChatMessage? latestMessage,
    required int unreadCount,
  }) {
    final otherName =
        (order.customerId == profile.id
                ? otherProfile?.storeName
                : otherProfile?.fullName)
            ?.trim();

    return ConversationPresentation(
      conversation: conversation,
      order: order,
      otherParticipantName: otherName == null || otherName.isEmpty
          ? 'مستخدم مِيْر'
          : otherName,
      latestMessage: latestMessage,
      unreadCount: unreadCount,
    );
  }

  Future<OrderConversation> getMyConversation(
    Session session,
    int orderId,
  ) async {
    final profile = await _getCurrentProfile(session);
    await _getAuthorizedOrder(session, profile, orderId, lock: false);
    final conversation = await _getConversationForOrder(session, orderId);
    if (conversation == null) {
      throw Exception('لم يتم العثور على محادثة هذا الطلب.');
    }
    return conversation;
  }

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

    final profile = await _getCurrentProfile(session);
    await _getAuthorizedOrder(session, profile, orderId, lock: false);
    final conversation = await _getConversationForOrder(session, orderId);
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
    final profile = await _getCurrentProfile(session);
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
      final order = await _getAuthorizedOrder(
        session,
        profile,
        orderId,
        lock: true,
        transaction: transaction,
      );

      final conversation = await _getConversationForOrder(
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
    final profile = await _getCurrentProfile(session);
    await _getAuthorizedOrder(session, profile, orderId, lock: false);

    final conversation = await _getConversationForOrder(session, orderId);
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

    final currentConversation = await _getConversationForOrder(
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
    final profile = await _getCurrentProfile(session);

    var updatedCount = 0;
    await session.db.transaction((transaction) async {
      await _getAuthorizedOrder(
        session,
        profile,
        orderId,
        lock: false,
        transaction: transaction,
      );
      final conversation = await _getConversationForOrder(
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
