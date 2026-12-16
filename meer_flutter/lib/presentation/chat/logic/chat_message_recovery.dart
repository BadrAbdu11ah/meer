import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/error/error_mapper.dart';

typedef ChatMessagesAfterLoader =
    Future<Either<Failure, List<ChatMessage>>> Function({
      required int orderId,
      required int limit,
      DateTime? afterCreatedAt,
      int? afterMessageId,
    });

class ChatMessageRecovery {
  ChatMessageRecovery({
    required this.loadPage,
    required this.pageSize,
  }) {
    if (pageSize < 1 || pageSize > 200) {
      throw ArgumentError.value(
        pageSize,
        'pageSize',
        'Must be from 1 to 200.',
      );
    }
  }

  final ChatMessagesAfterLoader loadPage;
  final int pageSize;

  /// Recovers all messages newer than the latest displayed message.
  ///
  /// Returns:
  /// - Right(messages) when recovery completes.
  /// - Left(failure) when a request or recovery operation fails.
  /// - null when the recovery is no longer valid.
  ///
  /// [canContinue] allows the caller to invalidate recovery when
  /// the active conversation changes, closes, or disconnects.
  Future<Either<Failure, List<ChatMessage>>?> recover({
    required int orderId,
    required List<ChatMessage> existingMessages,
    required bool Function() canContinue,
  }) async {
    final recoveredMessages = <ChatMessage>[];

    DateTime? cursorCreatedAt;
    int? cursorMessageId;

    try {
      if (!canContinue()) return null;

      // Start after the latest message already displayed.
      if (existingMessages.isNotEmpty) {
        final latestMessage = existingMessages.last;

        if (latestMessage.id == null) {
          throw StateError(
            'The latest displayed message has no persisted ID.',
          );
        }

        cursorCreatedAt = latestMessage.createdAt;
        cursorMessageId = latestMessage.id;
      }

      while (true) {
        if (!canContinue()) return null;

        final result = await loadPage(
          orderId: orderId,
          limit: pageSize,
          afterCreatedAt: cursorCreatedAt,
          afterMessageId: cursorMessageId,
        );

        // Do not use a response belonging to an outdated recovery.
        if (!canContinue()) return null;

        final failure = result.fold<Failure?>(
          (failure) => failure,
          (_) => null,
        );

        if (failure != null) {
          return Left(failure);
        }

        final page = result.fold(
          (_) => const <ChatMessage>[],
          (messages) => messages,
        );

        if (page.isEmpty) break;

        recoveredMessages.addAll(page);

        final lastMessage = page.last;

        if (lastMessage.id == null) {
          throw StateError(
            'A recovered message has no persisted ID.',
          );
        }

        // The ID is also part of the cursor to handle equal timestamps.
        cursorCreatedAt = lastMessage.createdAt;
        cursorMessageId = lastMessage.id;

        // A short page means the server has no more messages.
        if (page.length < pageSize) break;
      }

      if (!canContinue()) return null;

      return Right(recoveredMessages);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذر استعادة رسائل المحادثة. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }
}
