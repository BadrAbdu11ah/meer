import 'package:meer_server/src/errors/chat_errors.dart';
import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/services/chat_access_service.dart';
import 'package:serverpod/serverpod.dart';

class ChatConversationService {
  final ChatAccessService _accessService = ChatAccessService();

  Future<List<ConversationPresentation>> getMyConversations(
    Session session, {
    int limit = 20,
    int offset = 0,
  }) async {
    if (limit < 1 || limit > 100) {
      throw ChatErrors.invalidConversationPageLimit();
    }
    if (offset < 0) {
      throw ChatErrors.invalidPageOffset();
    }

    final profile = await _accessService.getCurrentProfile(session);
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
      throw ChatErrors.conversationNotFound();
    }
    return conversation;
  }
}
