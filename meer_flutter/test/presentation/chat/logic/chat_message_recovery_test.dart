import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/presentation/chat/logic/chat_message_recovery.dart';

import '../../../support/chat_test_fakes.dart';

void main() {
  group('ChatMessageRecovery', () {
    test('recovers messages across multiple pages', () async {
      final existing = makeChatMessage(
        id: 10,
        message: 'Existing',
      );
      final firstPage = [
        makeChatMessage(id: 11, message: 'Message 11'),
        makeChatMessage(id: 12, message: 'Message 12'),
      ];
      final secondPage = [
        makeChatMessage(id: 13, message: 'Message 13'),
      ];

      final pages = [firstPage, secondPage];
      final cursors = <({DateTime? createdAt, int? messageId})>[];
      final requestedLimits = <int>[];
      final requestedOrderIds = <int>[];

      final recovery = ChatMessageRecovery(
        pageSize: 2,
        loadPage:
            ({
              required int orderId,
              required int limit,
              DateTime? afterCreatedAt,
              int? afterMessageId,
            }) async {
              requestedOrderIds.add(orderId);
              requestedLimits.add(limit);
              cursors.add((
                createdAt: afterCreatedAt,
                messageId: afterMessageId,
              ));

              return Right<Failure, List<ChatMessage>>(pages.removeAt(0));
            },
      );

      final result = await recovery.recover(
        orderId: 70,
        existingMessages: [existing],
        canContinue: () => true,
      );

      expect(result, isNotNull);

      final recoveredMessages = result!.fold(
        (failure) => <ChatMessage>[],
        (messages) => messages,
      );

      expect(
        recoveredMessages.map((message) => message.id),
        [11, 12, 13],
      );

      expect(requestedOrderIds, [70, 70]);
      expect(requestedLimits, [2, 2]);

      expect(
        cursors,
        [
          (
            createdAt: existing.createdAt,
            messageId: existing.id,
          ),
          (
            createdAt: firstPage.last.createdAt,
            messageId: firstPage.last.id,
          ),
        ],
      );

      // A short second page means recovery is complete.
      expect(pages, isEmpty);
    });

    test('uses message ID to advance when timestamps are equal', () async {
      final timestamp = DateTime.utc(2026, 5, 10, 12);
      final existing = makeChatMessage(
        id: 1,
        message: 'Existing',
        createdAt: timestamp,
      );

      final secondMessage = makeChatMessage(
        id: 2,
        message: 'Second',
        createdAt: timestamp,
      );
      final thirdMessage = makeChatMessage(
        id: 3,
        message: 'Third',
        createdAt: timestamp,
      );

      final cursors = <({DateTime? createdAt, int? messageId})>[];

      final recovery = ChatMessageRecovery(
        pageSize: 1,
        loadPage:
            ({
              required int orderId,
              required int limit,
              DateTime? afterCreatedAt,
              int? afterMessageId,
            }) async {
              cursors.add((
                createdAt: afterCreatedAt,
                messageId: afterMessageId,
              ));

              if (afterMessageId == 1) {
                return Right<Failure, List<ChatMessage>>([secondMessage]);
              }

              if (afterMessageId == 2) {
                return Right<Failure, List<ChatMessage>>([thirdMessage]);
              }

              return Right<Failure, List<ChatMessage>>([]);
            },
      );

      final result = await recovery.recover(
        orderId: 71,
        existingMessages: [existing],
        canContinue: () => true,
      );

      expect(result, isNotNull);

      expect(
        result!.fold(
          (failure) => <int?>[],
          (messages) => messages.map((message) => message.id).toList(),
        ),
        [2, 3],
      );

      expect(
        cursors.map((cursor) => cursor.createdAt),
        [timestamp, timestamp, timestamp],
      );

      expect(
        cursors.map((cursor) => cursor.messageId),
        [1, 2, 3],
      );
    });

    test('stops when the server returns an empty page', () async {
      var requestCount = 0;

      final recovery = ChatMessageRecovery(
        pageSize: 30,
        loadPage:
            ({
              required int orderId,
              required int limit,
              DateTime? afterCreatedAt,
              int? afterMessageId,
            }) async {
              requestCount++;
              return Right<Failure, List<ChatMessage>>([]);
            },
      );

      final result = await recovery.recover(
        orderId: 72,
        existingMessages: [],
        canContinue: () => true,
      );

      expect(result, isNotNull);
      expect(
        result!.fold(
          (failure) => null,
          (messages) => messages,
        ),
        isEmpty,
      );
      expect(requestCount, 1);
    });

    test(
      'starts from the oldest page when there are no existing messages',
      () async {
        DateTime? receivedCursorCreatedAt;
        int? receivedCursorMessageId;

        final message = makeChatMessage(
          id: 1,
          message: 'First message',
        );

        final recovery = ChatMessageRecovery(
          pageSize: 30,
          loadPage:
              ({
                required int orderId,
                required int limit,
                DateTime? afterCreatedAt,
                int? afterMessageId,
              }) async {
                receivedCursorCreatedAt = afterCreatedAt;
                receivedCursorMessageId = afterMessageId;

                return Right<Failure, List<ChatMessage>>([message]);
              },
        );

        final result = await recovery.recover(
          orderId: 73,
          existingMessages: [],
          canContinue: () => true,
        );

        expect(result, isNotNull);
        expect(receivedCursorCreatedAt, isNull);
        expect(receivedCursorMessageId, isNull);
      },
    );

    test('returns the server failure without requesting more pages', () async {
      const failure = ServerFailure(
        'Unable to recover messages',
        code: 'CHAT_RECOVERY_FAILED',
      );

      var requestCount = 0;

      final recovery = ChatMessageRecovery(
        pageSize: 2,
        loadPage:
            ({
              required int orderId,
              required int limit,
              DateTime? afterCreatedAt,
              int? afterMessageId,
            }) async {
              requestCount++;
              return Left<Failure, List<ChatMessage>>(failure);
            },
      );

      final result = await recovery.recover(
        orderId: 74,
        existingMessages: [],
        canContinue: () => true,
      );

      expect(result, isNotNull);

      final actualFailure = result!.fold(
        (failure) => failure,
        (_) => null,
      );

      expect(actualFailure, same(failure));
      expect(requestCount, 1);
    });

    test('cancels recovery when the conversation becomes invalid', () async {
      final pageStarted = Completer<void>();
      final pageResponse = Completer<Either<Failure, List<ChatMessage>>>();

      var isValid = true;
      var requestCount = 0;

      final recovery = ChatMessageRecovery(
        pageSize: 1,
        loadPage:
            ({
              required int orderId,
              required int limit,
              DateTime? afterCreatedAt,
              int? afterMessageId,
            }) {
              requestCount++;

              if (!pageStarted.isCompleted) {
                pageStarted.complete();
              }

              return pageResponse.future;
            },
      );

      final recoveryFuture = recovery.recover(
        orderId: 75,
        existingMessages: [],
        canContinue: () => isValid,
      );

      await pageStarted.future;

      // The conversation changes while the page request is pending.
      isValid = false;

      pageResponse.complete(
        Right<Failure, List<ChatMessage>>([
          makeChatMessage(
            id: 1,
            message: 'Old conversation message',
          ),
        ]),
      );

      final result = await recoveryFuture;

      expect(result, isNull);
      expect(requestCount, 1);
    });

    test('returns a failure when a page has no persisted message ID', () async {
      final invalidMessage = ChatMessage(
        id: null,
        conversationId: 76,
        senderId: 10,
        message: 'Invalid message',
        createdAt: DateTime.utc(2026, 1, 1),
      );

      final recovery = ChatMessageRecovery(
        pageSize: 1,
        loadPage:
            ({
              required int orderId,
              required int limit,
              DateTime? afterCreatedAt,
              int? afterMessageId,
            }) async {
              return Right<Failure, List<ChatMessage>>([invalidMessage]);
            },
      );

      final result = await recovery.recover(
        orderId: 76,
        existingMessages: [],
        canContinue: () => true,
      );

      expect(result, isNotNull);
      expect(
        result!.fold(
          (failure) => failure,
          (_) => null,
        ),
        isA<Failure>(),
      );
    });
  });
}
