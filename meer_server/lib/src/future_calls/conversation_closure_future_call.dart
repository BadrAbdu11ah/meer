import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/generated/serverpod.dart';

class ConversationClosureFutureCall extends FutureCall {
  ConversationClosureFutureCall({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  static const sweepIdentifier = 'conversation-closure-sweep';
  static const sweepInterval = Duration(seconds: 15);
  static const sweepBatchSize = 100;

  final DateTime Function() _clock;

  static String identifierForConversation(int conversationId) =>
      'conversation-close-$conversationId';

  Future<void> closeConversation(
    Session session,
    int conversationId,
  ) async {
    await session.db.transaction((transaction) async {
      final conversation = await OrderConversation.db.findById(
        session,
        conversationId,
        lockMode: LockMode.forUpdate,
        transaction: transaction,
      );

      if (conversation == null || conversation.status != 'open') {
        return;
      }
      final closeAt = conversation.closeAt;
      if (closeAt == null) return;

      final now = _clock().toUtc();
      if (now.isBefore(closeAt)) {
        await _reschedule(session, conversation.id!, closeAt);
        return;
      }

      await _close(session, conversation, now, transaction);
    });
  }

  Future<void> sweepDueConversations(Session session) async {
    final now = _clock().toUtc();
    await session.db.transaction((transaction) async {
      final due = await OrderConversation.db.find(
        session,
        where: (c) =>
            c.status.equals('open') &
            c.closeAt.notEquals(null) &
            (c.closeAt <= now),
        orderBy: (c) => c.closeAt,
        limit: sweepBatchSize,
        lockMode: LockMode.forUpdate,
        transaction: transaction,
      );

      for (final conversation in due) {
        await _close(session, conversation, now, transaction);
      }
    });
  }

  Future<void> _reschedule(
    Session session,
    int conversationId,
    DateTime closeAt,
  ) async {
    final identifier = identifierForConversation(conversationId);
    await session.serverpod.futureCalls.cancel(identifier);
    await session.serverpod.futureCalls
        .callAtTime(closeAt, identifier: identifier)
        .conversationClosure
        .closeConversation(conversationId);
  }

  Future<void> _close(
    Session session,
    OrderConversation conversation,
    DateTime now,
    Transaction transaction,
  ) async {
    conversation.status = 'closed';
    conversation.closedAt = now;
    await OrderConversation.db.updateRow(
      session,
      conversation,
      transaction: transaction,
    );
    await session.serverpod.futureCalls.cancel(
      identifierForConversation(conversation.id!),
    );
  }
}
