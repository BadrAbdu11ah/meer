import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/chat/bloc/chat_bloc.dart';
import 'package:meer_flutter/repository/chat_repository.dart';

import '../../../support/chat_test_fakes.dart';

void main() {
  group('ChatBloc', () {
    late FakeChatApi api;

    setUp(() {
      api = FakeChatApi();
    });

    test('loads conversation, newest message page, and read status', () async {
      final conversation = makeConversationPresentation(
        orderId: 7,
      ).conversation;
      final messages = [
        makeChatMessage(id: 2, message: 'older'),
        makeChatMessage(id: 3, message: 'newer'),
      ];
      final stream = StreamController<ChatStreamEvent>.broadcast();
      api.getMyConversationHandler = (_) async => conversation;
      api.getMessagesHandler = (_, _, _, _) async => messages;
      api.markMessagesAsReadHandler = (_) async => 2;
      api.watchConversationHandler = (_) => stream.stream;
      final bloc = ChatBloc(ChatRepository(api: api), pageSize: 2);
      final loadedFuture = waitForState(
        bloc.stream,
        (state) => state is ChatLoaded && state.markedReadCount == 2,
      );

      bloc.add(const ChatEvent.loadRequested(orderId: 7));
      final loaded = await loadedFuture as ChatLoaded;

      expect(loaded.conversation, same(conversation));
      expect(loaded.messages.map((message) => message.id), [2, 3]);
      expect(loaded.hasMoreMessages, isTrue);
      expect(loaded.isClosed, isFalse);
      expect(api.messageRequests, [(7, 2, null, null)]);
      expect(api.readRequests, [7]);
      expect(api.watchedConversationIds, [7]);
      await bloc.close();
      await stream.close();
    });

    test(
      'requests the latest 30 messages when opening a conversation',
      () async {
        final latestMessages = List.generate(
          30,
          (index) => makeChatMessage(
            id: index + 1,
            message: 'message-$index',
          ),
        );
        api.getMyConversationHandler = (_) async =>
            makeConversationPresentation(orderId: 71).conversation;
        api.getMessagesHandler =
            (_, _, cursorCreatedAt, cursorMessageId) async {
              expect(cursorCreatedAt, isNull);
              expect(cursorMessageId, isNull);
              return latestMessages;
            };
        final bloc = ChatBloc(ChatRepository(api: api));
        final loadedFuture = waitForState(
          bloc.stream,
          (state) => state is ChatLoaded,
        );

        bloc.add(const ChatEvent.loadRequested(orderId: 71));
        final loaded = await loadedFuture as ChatLoaded;

        expect(loaded.messages, hasLength(30));
        expect(loaded.messages.first.id, 1);
        expect(loaded.messages.last.id, 30);
        expect(api.messageRequests, [(71, 30, null, null)]);
        await bloc.close();
      },
    );

    test('loads an empty conversation successfully', () async {
      api.getMyConversationHandler = (_) async =>
          makeConversationPresentation(orderId: 8).conversation;
      api.getMessagesHandler = (_, _, _, _) async => [];
      final bloc = ChatBloc(ChatRepository(api: api));
      final loadedFuture = waitForState(
        bloc.stream,
        (state) => state is ChatLoaded,
      );

      bloc.add(const ChatEvent.loadRequested(orderId: 8));
      final loaded = await loadedFuture as ChatLoaded;

      expect(loaded.messages, isEmpty);
      expect(loaded.hasMoreMessages, isFalse);
      await bloc.close();
    });

    test('emits an error when conversation loading fails', () async {
      api.getMyConversationHandler = (_) =>
          Future.error(StateError('conversation unavailable'));
      final bloc = ChatBloc(ChatRepository(api: api));
      final errorFuture = waitForState(
        bloc.stream,
        (state) => state is ChatError,
      );

      bloc.add(const ChatEvent.loadRequested(orderId: 18));
      final error = await errorFuture as ChatError;

      expect(error.message, contains('تعذر تحميل المحادثة'));
      expect(api.messageRequests, isEmpty);
      await bloc.close();
    });

    test(
      'cancels the stream and emits an error when initial messages fail',
      () async {
        var cancelled = false;
        final stream = StreamController<ChatStreamEvent>.broadcast(
          onCancel: () => cancelled = true,
        );
        api.getMyConversationHandler = (_) async =>
            makeConversationPresentation(orderId: 19).conversation;
        api.getMessagesHandler = (_, _, _, _) =>
            Future.error(StateError('messages unavailable'));
        api.watchConversationHandler = (_) => stream.stream;
        final bloc = ChatBloc(ChatRepository(api: api));
        final errorFuture = waitForState(
          bloc.stream,
          (state) => state is ChatError,
        );

        bloc.add(const ChatEvent.loadRequested(orderId: 19));
        final error = await errorFuture as ChatError;

        expect(error.message, contains('تعذر تحميل الرسائل'));
        expect(cancelled, isTrue);
        await bloc.close();
        await stream.close();
      },
    );

    test(
      'loads older pages before existing messages in chronological order',
      () async {
        final timestamp = DateTime.utc(2026, 1, 1, 12);
        final latestPage = [
          makeChatMessage(id: 4, message: 'four', createdAt: timestamp),
          makeChatMessage(id: 5, message: 'five', createdAt: timestamp),
        ];
        final olderPage = [
          makeChatMessage(id: 2, message: 'two', createdAt: timestamp),
          makeChatMessage(id: 3, message: 'three', createdAt: timestamp),
        ];
        api.getMyConversationHandler = (_) async =>
            makeConversationPresentation(orderId: 9).conversation;
        api.getMessagesHandler =
            (_, _, cursorCreatedAt, cursorMessageId) async {
              if (cursorCreatedAt == null && cursorMessageId == null) {
                return latestPage;
              }
              if (cursorCreatedAt == timestamp && cursorMessageId == 4) {
                return olderPage;
              }
              return [];
            };
        final bloc = ChatBloc(ChatRepository(api: api), pageSize: 2);
        final initialLoaded = waitForState(
          bloc.stream,
          (state) => state is ChatLoaded,
        );

        bloc.add(const ChatEvent.loadRequested(orderId: 9));
        await initialLoaded;
        final olderLoaded = waitForState(
          bloc.stream,
          (state) =>
              state is ChatLoaded &&
              state.messages.length == 4 &&
              !state.isLoadingOlder,
        );
        bloc.add(const ChatEvent.loadOlderRequested());
        final loaded = await olderLoaded as ChatLoaded;

        expect(loaded.messages.map((message) => message.id), [2, 3, 4, 5]);
        expect(api.messageRequests, [
          (9, 2, null, null),
          (9, 2, timestamp, 4),
        ]);
        await bloc.close();
      },
    );

    test(
      'accounts for live messages received during older-page loading',
      () async {
        final olderPage = Completer<List<ChatMessage>>();
        final olderPageStarted = Completer<void>();
        final stream = StreamController<ChatStreamEvent>.broadcast();
        api.getMyConversationHandler = (_) async =>
            makeConversationPresentation(orderId: 10).conversation;
        final timestamp = DateTime.utc(2026, 1, 1, 12);
        api.getMessagesHandler = (_, _, cursorCreatedAt, cursorMessageId) {
          if (cursorCreatedAt == null && cursorMessageId == null) {
            return Future.value([
              makeChatMessage(id: 4, message: 'four', createdAt: timestamp),
              makeChatMessage(id: 5, message: 'five', createdAt: timestamp),
            ]);
          }
          if (cursorCreatedAt == timestamp && cursorMessageId == 4) {
            olderPageStarted.complete();
            return olderPage.future;
          }
          return Future.value([]);
        };
        api.watchConversationHandler = (_) => stream.stream;
        final bloc = ChatBloc(ChatRepository(api: api), pageSize: 2);
        final initialLoaded = waitForState(
          bloc.stream,
          (state) => state is ChatLoaded,
        );

        bloc.add(const ChatEvent.loadRequested(orderId: 10));
        await initialLoaded;
        final olderLoaded = waitForState(
          bloc.stream,
          (state) =>
              state is ChatLoaded &&
              state.messages.length == 5 &&
              !state.isLoadingOlder,
        );
        bloc.add(const ChatEvent.loadOlderRequested());
        await olderPageStarted.future;
        stream.add(
          ChatStreamEvent(
            type: 'message',
            conversationId: 10,
            message: makeChatMessage(
              id: 6,
              message: 'six',
              createdAt: timestamp.add(const Duration(seconds: 1)),
            ),
          ),
        );
        olderPage.complete([
          makeChatMessage(id: 2, message: 'two', createdAt: timestamp),
          makeChatMessage(id: 3, message: 'three', createdAt: timestamp),
        ]);
        final loaded = await olderLoaded as ChatLoaded;

        expect(loaded.messages.map((message) => message.id), [2, 3, 4, 5, 6]);
        bloc.add(const ChatEvent.loadOlderRequested());
        await waitForState(
          bloc.stream,
          (state) => state is ChatLoaded && !state.hasMoreMessages,
        );
        expect(api.messageRequests, [
          (10, 2, null, null),
          (10, 2, timestamp, 4),
          (10, 2, timestamp, 2),
        ]);
        await bloc.close();
        await stream.close();
      },
    );

    test('sends valid text and updates messages after persistence', () async {
      final sent = makeChatMessage(id: 8, message: 'sent');
      api.getMyConversationHandler = (_) async =>
          makeConversationPresentation(orderId: 11).conversation;
      api.getMessagesHandler = (_, _, _, _) async => [];
      api.sendMessageHandler = (_, _) async => sent;
      final bloc = ChatBloc(ChatRepository(api: api));
      final loadedFuture = waitForState(
        bloc.stream,
        (state) => state is ChatLoaded,
      );

      bloc.add(const ChatEvent.loadRequested(orderId: 11));
      await loadedFuture;
      final messageSent = waitForState(
        bloc.stream,
        (state) =>
            state is ChatLoaded &&
            state.messages.any((message) => message.id == sent.id) &&
            !state.isSending,
      );
      bloc.add(const ChatEvent.sendMessageRequested(message: 'sent'));
      final loaded = await messageSent as ChatLoaded;

      expect(loaded.messages.single, same(sent));
      expect(api.sentMessages, [(11, 'sent')]);
      await bloc.close();
    });

    test('preserves existing messages when sending fails', () async {
      final existing = makeChatMessage(id: 1, message: 'existing');
      api.getMyConversationHandler = (_) async =>
          makeConversationPresentation(orderId: 12).conversation;
      api.getMessagesHandler = (_, _, _, _) async => [existing];
      api.sendMessageHandler = (_, _) =>
          Future.error(StateError('send failed'));
      final bloc = ChatBloc(ChatRepository(api: api));
      final loadedFuture = waitForState(
        bloc.stream,
        (state) => state is ChatLoaded,
      );

      bloc.add(const ChatEvent.loadRequested(orderId: 12));
      await loadedFuture;
      final sendFailed = waitForState(
        bloc.stream,
        (state) => state is ChatLoaded && state.error != null,
      );
      bloc.add(const ChatEvent.sendMessageRequested(message: 'new'));
      final loaded = await sendFailed as ChatLoaded;

      expect(loaded.messages, [existing]);
      expect(loaded.isSending, isFalse);
      expect(loaded.error, contains('تعذر إرسال الرسالة'));
      await bloc.close();
    });

    test('closes the conversation after a CHAT_CLOSED send failure', () async {
      final existing = makeChatMessage(id: 30, message: 'existing');
      api.getMyConversationHandler = (_) async =>
          makeConversationPresentation(orderId: 30).conversation;
      api.getMessagesHandler = (_, _, _, _) async => [existing];
      api.sendMessageHandler = (_, _) => Future.error(
        MeerException(code: 'CHAT_CLOSED', message: 'انتهت مدة المحادثة.'),
      );
      final bloc = ChatBloc(ChatRepository(api: api));
      final loaded = waitForState(
        bloc.stream,
        (state) => state is ChatLoaded,
      );

      bloc.add(const ChatEvent.loadRequested(orderId: 30));
      await loaded;
      final sendFailed = waitForState(
        bloc.stream,
        (state) =>
            state is ChatLoaded &&
            state.isClosed &&
            state.error != null &&
            !state.isSending,
      );
      bloc.add(const ChatEvent.sendMessageRequested(message: 'new'));
      final closed = await sendFailed as ChatLoaded;

      expect(closed.error, 'انتهت مدة المحادثة.');
      expect(closed.conversation.status, 'closed');
      expect(closed.conversation.closedAt, isNull);
      expect(closed.messages, [existing]);
      bloc.add(const ChatEvent.sendMessageRequested(message: 'after close'));
      await Future<void>.delayed(Duration.zero);
      expect(api.sentMessages, [(30, 'new')]);
      await bloc.close();
    });

    test(
      'ordinary network send failures do not close the conversation',
      () async {
        api.getMyConversationHandler = (_) async =>
            makeConversationPresentation(orderId: 31).conversation;
        api.getMessagesHandler = (_, _, _, _) async => [];
        api.sendMessageHandler = (_, _) => Future.error(
          const ServerpodClientNetworkException('socket at 10.0.0.5'),
        );
        final bloc = ChatBloc(ChatRepository(api: api));
        final loaded = waitForState(
          bloc.stream,
          (state) => state is ChatLoaded,
        );

        bloc.add(const ChatEvent.loadRequested(orderId: 31));
        await loaded;
        final sendFailed = waitForState(
          bloc.stream,
          (state) => state is ChatLoaded && state.error != null,
        );
        bloc.add(const ChatEvent.sendMessageRequested(message: 'hello'));
        final failed = await sendFailed as ChatLoaded;

        expect(failed.isClosed, isFalse);
        expect(failed.isSending, isFalse);
        expect(
          failed.error,
          'تعذر الاتصال بالخادم. تحقق من اتصالك بالإنترنت ثم حاول مرة أخرى.',
        );
        expect(failed.error, isNot(contains('10.0.0.5')));
        await bloc.close();
      },
    );

    test('ignores a second send while the first send is pending', () async {
      final pendingSend = Completer<ChatMessage>();
      api.getMyConversationHandler = (_) async =>
          makeConversationPresentation(orderId: 17).conversation;
      api.getMessagesHandler = (_, _, _, _) async => [];
      api.sendMessageHandler = (_, _) => pendingSend.future;
      final bloc = ChatBloc(ChatRepository(api: api));
      final loadedFuture = waitForState(
        bloc.stream,
        (state) => state is ChatLoaded,
      );

      bloc.add(const ChatEvent.loadRequested(orderId: 17));
      await loadedFuture;
      final sending = waitForState(
        bloc.stream,
        (state) => state is ChatLoaded && state.isSending,
      );
      bloc.add(const ChatEvent.sendMessageRequested(message: 'once'));
      await sending;
      bloc.add(const ChatEvent.sendMessageRequested(message: 'twice'));
      await Future<void>.delayed(Duration.zero);

      expect(api.sentMessages, [(17, 'once')]);
      pendingSend.complete(makeChatMessage(id: 17, message: 'once'));
      final sent = waitForState(
        bloc.stream,
        (state) =>
            state is ChatLoaded &&
            !state.isSending &&
            state.messages.any((message) => message.id == 17),
      );
      await sent;
      await bloc.close();
    });

    for (final invalidMessage in ['', ' \t\n ', 'x' * 2001]) {
      test('rejects invalid text of length ${invalidMessage.length}', () async {
        api.getMyConversationHandler = (_) async =>
            makeConversationPresentation(orderId: 13).conversation;
        api.getMessagesHandler = (_, _, _, _) async => [];
        final bloc = ChatBloc(ChatRepository(api: api));
        final loadedFuture = waitForState(
          bloc.stream,
          (state) => state is ChatLoaded,
        );

        bloc.add(const ChatEvent.loadRequested(orderId: 13));
        await loadedFuture;
        final rejected = waitForState(
          bloc.stream,
          (state) => state is ChatLoaded && state.error != null,
        );
        bloc.add(ChatEvent.sendMessageRequested(message: invalidMessage));
        final loaded = await rejected as ChatLoaded;

        expect(loaded.messages, isEmpty);
        expect(api.sentMessages, isEmpty);
        await bloc.close();
      });
    }

    test(
      'adds new stream messages only once and updates closed state',
      () async {
        final stream = StreamController<ChatStreamEvent>.broadcast();
        api.getMyConversationHandler = (_) async =>
            makeConversationPresentation(orderId: 14).conversation;
        api.getMessagesHandler = (_, _, _, _) async => [];
        api.watchConversationHandler = (_) => stream.stream;
        final bloc = ChatBloc(ChatRepository(api: api));
        final loadedFuture = waitForState(
          bloc.stream,
          (state) => state is ChatLoaded,
        );

        bloc.add(const ChatEvent.loadRequested(orderId: 14));
        await loadedFuture;

        final incoming = makeChatMessage(id: 9, message: 'incoming');
        final received = waitForState(
          bloc.stream,
          (state) =>
              state is ChatLoaded &&
              state.messages.any((message) => message.id == incoming.id),
        );
        final messageEvent = ChatStreamEvent(
          type: 'message',
          conversationId: 14,
          message: incoming,
        );
        stream
          ..add(messageEvent)
          ..add(messageEvent);
        final withMessage = await received as ChatLoaded;
        await Future<void>.delayed(Duration.zero);
        expect(withMessage.messages, [incoming]);
        expect((bloc.state as ChatLoaded).messages, [incoming]);

        final closed = waitForState(
          bloc.stream,
          (state) => state is ChatLoaded && state.isClosed,
        );
        stream.add(
          ChatStreamEvent(
            type: 'closed',
            conversationId: 14,
            closedAt: DateTime.utc(2026, 2, 1),
          ),
        );
        final closedState = await closed as ChatLoaded;
        expect(closedState.conversation.status, 'closed');

        bloc.add(const ChatEvent.sendMessageRequested(message: 'after close'));
        await Future<void>.delayed(Duration.zero);
        expect(api.sentMessages, isEmpty);
        await bloc.close();
        await stream.close();
      },
    );

    test('cancels the active stream when the bloc closes', () async {
      var cancelled = false;
      final stream = StreamController<ChatStreamEvent>.broadcast(
        onCancel: () => cancelled = true,
      );
      api.getMyConversationHandler = (_) async =>
          makeConversationPresentation(orderId: 15).conversation;
      api.getMessagesHandler = (_, _, _, _) async => [];
      api.watchConversationHandler = (_) => stream.stream;
      final bloc = ChatBloc(ChatRepository(api: api));
      final loaded = waitForState(
        bloc.stream,
        (state) => state is ChatLoaded,
      );

      bloc.add(const ChatEvent.loadRequested(orderId: 15));
      await loaded;
      await bloc.close();

      expect(cancelled, isTrue);
      await stream.close();
    });

    test('surfaces stream failures in the loaded state', () async {
      final stream = StreamController<ChatStreamEvent>.broadcast();
      api.getMyConversationHandler = (_) async =>
          makeConversationPresentation(orderId: 16).conversation;
      api.getMessagesHandler = (_, _, _, _) async => [];
      api.watchConversationHandler = (_) => stream.stream;
      final bloc = ChatBloc(ChatRepository(api: api));
      final loaded = waitForState(
        bloc.stream,
        (state) => state is ChatLoaded,
      );

      bloc.add(const ChatEvent.loadRequested(orderId: 16));
      await loaded;
      final failed = waitForState(
        bloc.stream,
        (state) => state is ChatLoaded && state.error != null,
      );
      stream.addError(StateError('connection lost'));
      final state = await failed as ChatLoaded;

      expect(state.error, 'انقطع الاتصال');
      expect(state.error, isNot(contains('connection lost')));
      expect(state.isClosed, isFalse);
      await bloc.close();
      await stream.close();
    });

    test(
      'closes the conversation for a typed CHAT_CLOSED stream error',
      () async {
        final stream = StreamController<ChatStreamEvent>.broadcast();
        final existing = makeChatMessage(id: 32, message: 'kept');
        api.getMyConversationHandler = (_) async =>
            makeConversationPresentation(orderId: 32).conversation;
        api.getMessagesHandler = (_, _, _, _) async => [existing];
        api.watchConversationHandler = (_) => stream.stream;
        final bloc = ChatBloc(ChatRepository(api: api));
        final loaded = waitForState(
          bloc.stream,
          (state) => state is ChatLoaded,
        );

        bloc.add(const ChatEvent.loadRequested(orderId: 32));
        await loaded;
        final closed = waitForState(
          bloc.stream,
          (state) => state is ChatLoaded && state.isClosed,
        );
        stream.addError(
          MeerException(code: 'CHAT_CLOSED', message: 'انتهت مدة المحادثة.'),
        );
        final closedState = await closed as ChatLoaded;

        expect(closedState.error, 'انتهت مدة المحادثة.');
        expect(closedState.conversation.status, 'closed');
        expect(closedState.conversation.closedAt, isNull);
        expect(closedState.messages, [existing]);
        expect(closedState.isSending, isFalse);
        await bloc.close();
        await stream.close();
      },
    );
  });
}
