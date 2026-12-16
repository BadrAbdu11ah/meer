import 'package:flutter_test/flutter_test.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/chat/logic/chat_message_buffer.dart';

import '../../../support/chat_test_fakes.dart';

void main() {
  group('ChatMessageBuffer', () {
    late ChatMessageBuffer buffer;

    setUp(() {
      buffer = ChatMessageBuffer();
    });

    test('registers and buffers a new stream message', () {
      final message = makeChatMessage(
        id: 1,
        message: 'Hello',
      );

      final registered = buffer.registerStreamMessage(
        message,
        bufferWhileLoading: true,
      );

      expect(registered, isTrue);
      expect(buffer.takePendingMessages(), [message]);
    });

    test('rejects duplicate stream messages', () {
      final message = makeChatMessage(
        id: 1,
        message: 'Hello',
      );

      expect(
        buffer.registerStreamMessage(
          message,
          bufferWhileLoading: true,
        ),
        isTrue,
      );

      final duplicate = makeChatMessage(
        id: 1,
        message: 'Different content',
      );

      expect(
        buffer.registerStreamMessage(
          duplicate,
          bufferWhileLoading: true,
        ),
        isFalse,
      );

      expect(buffer.takePendingMessages(), [message]);
    });

    test('does not buffer a stream message when not loading', () {
      final message = makeChatMessage(
        id: 1,
        message: 'Hello',
      );

      expect(
        buffer.registerStreamMessage(
          message,
          bufferWhileLoading: false,
        ),
        isTrue,
      );

      expect(buffer.takePendingMessages(), isEmpty);

      // The message is still known and must not be processed again.
      expect(
        buffer.registerStreamMessage(
          message,
          bufferWhileLoading: true,
        ),
        isFalse,
      );
    });

    test('registers server messages and rejects their stream duplicates', () {
      final message = makeChatMessage(
        id: 1,
        message: 'Already loaded',
      );

      buffer.registerMessages([message]);

      expect(
        buffer.registerStreamMessage(
          message,
          bufferWhileLoading: true,
        ),
        isFalse,
      );

      expect(buffer.takePendingMessages(), isEmpty);
    });

    test('takes pending messages and clears the pending buffer', () {
      final first = makeChatMessage(id: 1, message: 'First');
      final second = makeChatMessage(id: 2, message: 'Second');

      buffer.registerStreamMessage(
        first,
        bufferWhileLoading: true,
      );
      buffer.registerStreamMessage(
        second,
        bufferWhileLoading: true,
      );

      expect(buffer.takePendingMessages(), [first, second]);
      expect(buffer.takePendingMessages(), isEmpty);
    });

    test('excludes messages already returned by the server', () {
      final existing = makeChatMessage(
        id: 1,
        message: 'Existing',
      );
      final pending = makeChatMessage(
        id: 2,
        message: 'New',
      );

      buffer.registerStreamMessage(
        existing,
        bufferWhileLoading: true,
      );
      buffer.registerStreamMessage(
        pending,
        bufferWhileLoading: true,
      );

      final result = buffer.takePendingMessagesExcluding([existing]);

      expect(result, [pending]);
      expect(buffer.takePendingMessages(), isEmpty);
    });

    test('clears known messages and pending messages', () {
      final message = makeChatMessage(
        id: 1,
        message: 'Hello',
      );

      buffer.registerStreamMessage(
        message,
        bufferWhileLoading: true,
      );

      buffer.clear();

      expect(buffer.takePendingMessages(), isEmpty);

      // The message can be registered again after clearing.
      expect(
        buffer.registerStreamMessage(
          message,
          bufferWhileLoading: true,
        ),
        isTrue,
      );
    });

    test('merges messages without duplicates and sorts chronologically', () {
      final first = makeChatMessage(
        id: 1,
        message: 'First',
        createdAt: DateTime.utc(2026, 1, 1, 10),
      );
      final second = makeChatMessage(
        id: 2,
        message: 'Second',
        createdAt: DateTime.utc(2026, 1, 1, 11),
      );
      final third = makeChatMessage(
        id: 3,
        message: 'Third',
        createdAt: DateTime.utc(2026, 1, 1, 12),
      );

      final result = buffer.merge([
        third,
        first,
        second,
        first,
      ]);

      expect(result.map((message) => message.id), [1, 2, 3]);
    });

    test('keeps the first message when duplicate IDs are merged', () {
      final original = makeChatMessage(
        id: 1,
        message: 'Original',
      );
      final duplicate = makeChatMessage(
        id: 1,
        message: 'Duplicate',
      );

      final result = buffer.merge([original, duplicate]);

      expect(result, [original]);
      expect(result.single.message, 'Original');
    });

    test('uses message content and metadata when ID is null', () {
      final createdAt = DateTime.utc(2026, 1, 1);

      final first = ChatMessage(
        id: null,
        conversationId: 1,
        senderId: 10,
        message: 'Hello',
        createdAt: createdAt,
        readAt: null,
      );

      final duplicate = ChatMessage(
        id: null,
        conversationId: 1,
        senderId: 10,
        message: 'Hello',
        createdAt: createdAt,
        readAt: null,
      );

      final different = ChatMessage(
        id: null,
        conversationId: 1,
        senderId: 20,
        message: 'Hello',
        createdAt: createdAt,
        readAt: null,
      );

      expect(
        buffer.merge([first, duplicate, different]),
        [first, different],
      );
    });

    test('uses message IDs to order messages with the same creation time', () {
      final createdAt = DateTime.utc(2026, 1, 1, 10);

      final second = makeChatMessage(
        id: 2,
        message: 'Second',
        createdAt: createdAt,
      );
      final first = makeChatMessage(
        id: 1,
        message: 'First',
        createdAt: createdAt,
      );

      final result = buffer.merge([second, first]);

      expect(result.map((message) => message.id), [1, 2]);
    });
  });
}
