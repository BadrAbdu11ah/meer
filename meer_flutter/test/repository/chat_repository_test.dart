import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/repository/chat_repository.dart';

import '../support/chat_test_fakes.dart';

void main() {
  group('ChatRepository', () {
    late FakeChatApi api;
    late ChatRepository repository;

    setUp(() {
      api = FakeChatApi();
      repository = ChatRepository(api: api);
    });

    test('passes conversation pagination to the generated API', () async {
      final conversations = [
        makeConversationPresentation(orderId: 1),
        makeConversationPresentation(orderId: 2, status: 'closed'),
      ];
      api.getMyConversationsHandler = (limit, offset) async => conversations;

      final result = await repository.getMyConversations(limit: 15, offset: 30);

      expect(result.getOrElse((_) => []), same(conversations));
      expect(api.conversationRequests, [(15, 30)]);
    });

    test('fetches a conversation by order ID', () async {
      final conversation = makeConversationPresentation(
        orderId: 7,
      ).conversation;
      api.getMyConversationHandler = (_) async => conversation;

      final result = await repository.getMyConversation(7);

      expect(result.getOrElse((_) => conversation), same(conversation));
      expect(api.conversationIdsRequested, [7]);
    });

    test('passes message cursor and page size through unchanged', () async {
      final cursorCreatedAt = DateTime.utc(2026, 1, 1, 12);
      final messages = [makeChatMessage(id: 3, message: 'older')];
      api.getMessagesHandler = (_, _, _, _) async => messages;

      final result = await repository.getMessages(
        4,
        limit: 10,
        cursorCreatedAt: cursorCreatedAt,
        cursorMessageId: 20,
      );

      expect(result.getOrElse((_) => []), same(messages));
      expect(api.messageRequests, [(4, 10, cursorCreatedAt, 20)]);
    });

    test(
      'passes forward message cursor and page size through unchanged',
      () async {
        final afterCreatedAt = DateTime.utc(2026, 1, 1, 12);
        final messages = [
          makeChatMessage(id: 4, message: 'newer'),
        ];

        api.getMessagesAfterHandler = (_, _, _, _) async => messages;

        final result = await repository.getMessagesAfter(
          4,
          limit: 10,
          afterCreatedAt: afterCreatedAt,
          afterMessageId: 20,
        );

        expect(result.getOrElse((_) => []), same(messages));
        expect(
          api.messagesAfterRequests,
          [(4, 10, afterCreatedAt, 20)],
        );
      },
    );

    test('defaults forward message retrieval to the first page', () async {
      api.getMessagesAfterHandler = (_, _, _, _) async => [];

      await repository.getMessagesAfter(4);

      expect(api.messagesAfterRequests, [(4, 30, null, null)]);
    });

    test('maps getMessagesAfter RPC failures to ServerFailure', () async {
      api.getMessagesAfterHandler = (_, _, _, _) =>
          Future.error(StateError('request failed'));

      final result = await repository.getMessagesAfter(4);

      expect(result.isLeft(), isTrue);
      expect(
        result.fold((failure) => failure, (_) => null),
        isA<ServerFailure>(),
      );
    });

    test(
      'defaults message retrieval to the latest page without a cursor',
      () async {
        api.getMessagesHandler = (_, _, _, _) async => [];

        await repository.getMessages(4);

        expect(api.messageRequests, [(4, 30, null, null)]);
      },
    );

    test('sends a message and marks incoming messages as read', () async {
      final message = makeChatMessage(id: 9, message: 'hello');
      api.sendMessageHandler = (_, _) async => message;
      api.markMessagesAsReadHandler = (_) async => 2;

      final sent = await repository.sendMessage(4, 'hello');
      final read = await repository.markMessagesAsRead(4);

      expect(sent.getOrElse((_) => message), same(message));
      expect(read.getOrElse((_) => -1), 2);
      expect(api.sentMessages, [(4, 'hello')]);
      expect(api.readRequests, [4]);
    });

    test('maps RPC failures to ServerFailure', () async {
      api.getMyConversationsHandler = (_, _) =>
          Future.error(StateError('request failed'));

      final result = await repository.getMyConversations();

      expect(result.isLeft(), isTrue);
      expect(
        result.fold((failure) => failure, (_) => null),
        isA<ServerFailure>(),
      );
    });

    test('maps network failures to OfflineFailure', () async {
      api.getMyConversationHandler = (_) =>
          Future.error(const ServerpodClientNetworkException('offline'));

      final result = await repository.getMyConversation(1);

      expect(
        result.fold((failure) => failure, (_) => null),
        isA<OfflineFailure>(),
      );
    });

    test('preserves typed server errors from RPC calls', () async {
      api.sendMessageHandler = (_, _) => Future.error(
        MeerException(code: 'CHAT_CLOSED', message: 'المحادثة مغلقة.'),
      );

      final result = await repository.sendMessage(4, 'hello');
      final failure = result.fold((value) => value, (_) => null);

      expect(failure, isA<ServerFailure>());
      expect(failure?.code, 'CHAT_CLOSED');
      expect(failure?.message, 'المحادثة مغلقة.');
    });

    test('exposes stream events and maps stream errors', () async {
      final controller = StreamController<ChatStreamEvent>();
      api.watchConversationHandler = (_) => controller.stream;
      final event = ChatStreamEvent(type: 'closed', conversationId: 1);
      final firstEvent = repository.watchConversation(1).first;
      controller.add(event);

      expect(await firstEvent, same(event));
      await controller.close();

      final failingController = StreamController<ChatStreamEvent>();
      api.watchConversationHandler = (_) => failingController.stream;
      final errorFuture = expectLater(
        repository.watchConversation(2),
        emitsError(
          isA<ServerFailure>()
              .having((failure) => failure.message, 'message', 'انقطع الاتصال')
              .having((failure) => failure.code, 'code', isNull),
        ),
      );
      failingController.addError(
        StateError('database password at 10.0.0.5'),
      );
      await failingController.close();
      await errorFuture;
      expect(api.watchedConversationIds, [1, 2]);
    });
  });
}
