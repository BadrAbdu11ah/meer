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

    test(
      'ignores a queued stream failure from the previous conversation',
      () async {
        final firstStream = StreamController<ChatStreamEvent>.broadcast(
          sync: true,
        );
        final secondStream = StreamController<ChatStreamEvent>.broadcast(
          sync: true,
        );

        final firstMessage = makeChatMessage(
          id: 101,
          message: 'First conversation message',
        );

        final secondMessage = makeChatMessage(
          id: 202,
          message: 'Second conversation message',
        );

        api.getMyConversationHandler = (orderId) async =>
            makeConversationPresentation(orderId: orderId).conversation;

        api.getMessagesHandler = (orderId, _, _, _) async {
          return orderId == 101 ? [firstMessage] : [secondMessage];
        };

        api.watchConversationHandler = (orderId) {
          return orderId == 101 ? firstStream.stream : secondStream.stream;
        };

        final bloc = ChatBloc(ChatRepository(api: api));

        final firstLoadedFuture = waitForState(
          bloc.stream,
          (state) =>
              state is ChatLoaded &&
              state.messages.any((message) => message.id == 101),
        );

        bloc.add(const ChatEvent.loadRequested(orderId: 101));

        await firstLoadedFuture;

        final secondLoadedFuture = waitForState(
          bloc.stream,
          (state) =>
              state is ChatLoaded &&
              state.messages.any((message) => message.id == 202),
        );

        // Queue the new conversation request first.
        bloc.add(const ChatEvent.loadRequested(orderId: 202));

        // Immediately deliver an error from the previous stream.
        // Its failure event is queued after the new load request.
        firstStream.addError(
          StateError('late failure from previous conversation'),
        );

        final secondLoaded = await secondLoadedFuture as ChatLoaded;

        expect(secondLoaded.messages, [secondMessage]);
        expect(secondLoaded.error, isNull);
        expect(secondLoaded.isStreamDisconnected, isFalse);
        expect(secondLoaded.isReconnecting, isFalse);

        // The previous subscription must be cancelled.
        expect(firstStream.hasListener, isFalse);

        // The new subscription must remain active.
        expect(secondStream.hasListener, isTrue);

        expect(api.watchedConversationIds, [101, 202]);

        await bloc.close();
        await firstStream.close();
        await secondStream.close();
      },
    );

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
      expect(state.isStreamDisconnected, isTrue);
      expect(state.isReconnecting, isFalse);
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

    test(
      'reconnects after stream failure without reloading messages',
      () async {
        final firstStream = StreamController<ChatStreamEvent>.broadcast();
        final secondStream = StreamController<ChatStreamEvent>.broadcast();

        final existing = makeChatMessage(
          id: 1,
          conversationId: 16,
          message: 'Existing message',
        );

        var watchCalls = 0;

        api.getMyConversationHandler = (_) async =>
            makeConversationPresentation(orderId: 16).conversation;

        api.getMessagesHandler = (_, _, _, _) async => [existing];

        api.watchConversationHandler = (_) {
          watchCalls++;
          return watchCalls == 1 ? firstStream.stream : secondStream.stream;
        };

        final bloc = ChatBloc(ChatRepository(api: api));

        final loadedFuture = waitForState(
          bloc.stream,
          (state) => state is ChatLoaded,
        );

        bloc.add(const ChatEvent.loadRequested(orderId: 16));

        await loadedFuture;

        final disconnectedFuture = waitForState(
          bloc.stream,
          (state) => state is ChatLoaded && state.isStreamDisconnected,
        );

        firstStream.addError(StateError('connection lost'));

        final disconnected = await disconnectedFuture as ChatLoaded;

        expect(disconnected.isClosed, isFalse);
        expect(disconnected.messages, [existing]);

        final reconnectedFuture = waitForState(
          bloc.stream,
          (state) =>
              state is ChatLoaded &&
              !state.isStreamDisconnected &&
              !state.isReconnecting,
        );

        bloc.add(const ChatEvent.reconnectRequested());

        final reconnected = await reconnectedFuture as ChatLoaded;

        expect(watchCalls, 2);
        expect(api.messageRequests, hasLength(1));
        expect(reconnected.messages, [existing]);

        // Events from the old stream must no longer be received.
        firstStream.add(
          ChatStreamEvent(
            type: 'message',
            conversationId: 16,
            message: makeChatMessage(
              id: 2,
              conversationId: 16,
              message: 'Old stream message',
            ),
          ),
        );

        await Future<void>.delayed(Duration.zero);

        expect((bloc.state as ChatLoaded).messages, [existing]);

        // The new stream must deliver messages normally.
        final newMessageFuture = waitForState(
          bloc.stream,
          (state) => state is ChatLoaded && state.messages.length == 2,
        );

        secondStream.add(
          ChatStreamEvent(
            type: 'message',
            conversationId: 16,
            message: makeChatMessage(
              id: 3,
              conversationId: 16,
              message: 'New stream message',
            ),
          ),
        );

        final updated = await newMessageFuture as ChatLoaded;

        expect(updated.messages.map((message) => message.id), [1, 3]);
        expect(api.messageRequests, hasLength(1));

        await bloc.close();
        await firstStream.close();
        await secondStream.close();
      },
    );

    test('marks incoming messages as read once per throttle window', () async {
      final stream = StreamController<ChatStreamEvent>.broadcast();

      api.getMyConversationHandler = (_) async =>
          makeConversationPresentation(orderId: 51).conversation;
      api.getMessagesHandler = (_, _, _, _) async => [];
      api.watchConversationHandler = (_) => stream.stream;

      final bloc = ChatBloc(ChatRepository(api: api));

      final loadedFuture = waitForState(
        bloc.stream,
        (state) => state is ChatLoaded,
      );

      bloc.add(
        const ChatEvent.loadRequested(
          orderId: 51,
          currentUserProfileId: 17,
        ),
      );

      await loadedFuture;

      // Initial read request.
      expect(api.readRequests, [51]);

      stream.add(
        ChatStreamEvent(
          type: 'message',
          conversationId: 51,
          message: makeChatMessage(
            id: 1,
            conversationId: 51,
            senderId: 17,
            message: 'My own message',
          ),
        ),
      );

      stream
        ..add(
          ChatStreamEvent(
            type: 'message',
            conversationId: 51,
            message: makeChatMessage(
              id: 2,
              conversationId: 51,
              senderId: 52,
              message: 'Incoming first',
            ),
          ),
        )
        ..add(
          ChatStreamEvent(
            type: 'message',
            conversationId: 51,
            message: makeChatMessage(
              id: 3,
              conversationId: 51,
              senderId: 52,
              message: 'Incoming second',
            ),
          ),
        );

      await waitForState(
        bloc.stream,
        (state) => state is ChatLoaded && state.messages.length == 3,
      );

      await Future<void>.delayed(const Duration(milliseconds: 650));

      // The initial request plus one throttled request for both incoming messages.
      expect(api.readRequests, [51, 51]);

      await bloc.close();
      await stream.close();
    });

    test(
      'queues the new conversation read and ignores the previous conversation result',
      () async {
        final firstReadStarted = Completer<void>();
        final firstReadResponse = Completer<int>();

        final secondReadStarted = Completer<void>();
        final secondReadResponse = Completer<int>();

        final firstConversation = makeConversationPresentation(
          orderId: 61,
        ).conversation;
        final secondConversation = makeConversationPresentation(
          orderId: 62,
        ).conversation;

        api.getMyConversationHandler = (orderId) async {
          return orderId == 61 ? firstConversation : secondConversation;
        };

        api.getMessagesHandler = (_, _, _, _) async => [];

        api.watchConversationHandler = (_) =>
            const Stream<ChatStreamEvent>.empty();

        api.markMessagesAsReadHandler = (orderId) {
          if (orderId == 61) {
            firstReadStarted.complete();
            return firstReadResponse.future;
          }

          if (orderId == 62) {
            secondReadStarted.complete();
            return secondReadResponse.future;
          }

          return Future.value(0);
        };

        final bloc = ChatBloc(ChatRepository(api: api));
        addTearDown(bloc.close);

        // Open the first conversation.
        final firstLoadedFuture = waitForState(
          bloc.stream,
          (state) =>
              state is ChatLoaded &&
              identical(state.conversation, firstConversation),
        );

        bloc.add(
          const ChatEvent.loadRequested(
            orderId: 61,
            currentUserProfileId: 17,
          ),
        );

        await firstLoadedFuture;
        await firstReadStarted.future.timeout(const Duration(seconds: 2));

        // Open the second conversation while the first read request is running.
        final secondLoadedFuture = waitForState(
          bloc.stream,
          (state) =>
              state is ChatLoaded &&
              identical(state.conversation, secondConversation),
        );

        bloc.add(
          const ChatEvent.loadRequested(
            orderId: 62,
            currentUserProfileId: 17,
          ),
        );

        final secondLoaded = await secondLoadedFuture;

        // The second read request must wait for the first request.
        expect(api.readRequests, [61]);

        // Complete the old request with a result that must be ignored.
        firstReadResponse.complete(99);

        await secondReadStarted.future.timeout(const Duration(seconds: 2));

        expect(api.readRequests, [61, 62]);

        // The old request must not update the second conversation's state.
        expect(bloc.state, same(secondLoaded));

        // Complete the second conversation's read request.
        secondReadResponse.complete(2);

        await waitForState(
          bloc.stream,
          (state) =>
              state is ChatLoaded &&
              identical(state.conversation, secondConversation) &&
              state.markedReadCount == 2,
        );

        expect(api.readRequests, [61, 62]);
      },
    );

    test(
      'does not lose read requests received while marking is in progress',
      () async {
        final stream = StreamController<ChatStreamEvent>.broadcast();
        final secondReadStarted = Completer<void>();
        final secondReadResponse = Completer<int>();

        var readCallCount = 0;

        api.getMyConversationHandler = (_) async =>
            makeConversationPresentation(orderId: 52).conversation;
        api.getMessagesHandler = (_, _, _, _) async => [];
        api.watchConversationHandler = (_) => stream.stream;

        api.markMessagesAsReadHandler = (_) {
          readCallCount++;

          if (readCallCount == 2) {
            secondReadStarted.complete();
            return secondReadResponse.future;
          }

          return Future.value(readCallCount);
        };

        final bloc = ChatBloc(ChatRepository(api: api));

        final loadedFuture = waitForState(
          bloc.stream,
          (state) => state is ChatLoaded,
        );

        bloc.add(
          const ChatEvent.loadRequested(
            orderId: 52,
            currentUserProfileId: 17,
          ),
        );

        await loadedFuture;

        stream.add(
          ChatStreamEvent(
            type: 'message',
            conversationId: 52,
            message: makeChatMessage(
              id: 1,
              conversationId: 52,
              senderId: 52,
              message: 'First incoming message',
            ),
          ),
        );

        await secondReadStarted.future.timeout(const Duration(seconds: 2));

        // This message arrives while the second read request is still running.
        final thirdMessageReceived = waitForState(
          bloc.stream,
          (state) => state is ChatLoaded && state.messages.length == 2,
        );

        stream.add(
          ChatStreamEvent(
            type: 'message',
            conversationId: 52,
            message: makeChatMessage(
              id: 2,
              conversationId: 52,
              senderId: 52,
              message: 'Second incoming message',
            ),
          ),
        );

        await thirdMessageReceived;

        secondReadResponse.complete(2);

        await Future<void>.delayed(const Duration(milliseconds: 650));

        // Initial request + active request + queued follow-up request.
        expect(readCallCount, 3);
        expect(api.readRequests, [52, 52, 52]);

        await bloc.close();
        await stream.close();
      },
    );

    test('recovers all missed messages across multiple pages', () async {
      final firstStream = StreamController<ChatStreamEvent>.broadcast();
      final secondStream = StreamController<ChatStreamEvent>.broadcast();

      final existing = makeChatMessage(
        id: 1,
        conversationId: 56,
        message: 'Existing message',
      );

      final missedMessages = [
        for (var id = 2; id <= 5; id++)
          makeChatMessage(
            id: id,
            conversationId: 56,
            senderId: 52,
            message: 'Recovered $id',
          ),
      ];

      var watchCalls = 0;

      api.getMyConversationHandler = (_) async =>
          makeConversationPresentation(orderId: 56).conversation;

      api.getMessagesHandler = (_, _, _, _) async => [existing];

      api.watchConversationHandler = (_) {
        watchCalls++;
        return watchCalls == 1 ? firstStream.stream : secondStream.stream;
      };

      api.getMessagesAfterHandler =
          (
            orderId,
            limit,
            afterCreatedAt,
            afterMessageId,
          ) async {
            if (afterMessageId == 1) {
              return missedMessages.sublist(0, 2);
            }

            if (afterMessageId == 3) {
              return missedMessages.sublist(2, 4);
            }

            if (afterMessageId == 5) {
              return [];
            }

            throw StateError('Unexpected recovery cursor: $afterMessageId');
          };

      final bloc = ChatBloc(
        ChatRepository(api: api),
        pageSize: 2,
      );

      final loadedFuture = waitForState(
        bloc.stream,
        (state) => state is ChatLoaded,
      );

      bloc.add(
        const ChatEvent.loadRequested(
          orderId: 56,
          currentUserProfileId: 17,
        ),
      );

      await loadedFuture;

      final disconnectedFuture = waitForState(
        bloc.stream,
        (state) => state is ChatLoaded && state.isStreamDisconnected,
      );

      firstStream.addError(StateError('connection lost'));

      await disconnectedFuture;

      final recoveredFuture = waitForState(
        bloc.stream,
        (state) =>
            state is ChatLoaded &&
            state.messages.length == 5 &&
            !state.isStreamDisconnected &&
            !state.isReconnecting,
      );

      bloc.add(const ChatEvent.reconnectRequested());

      final recovered = await recoveredFuture as ChatLoaded;

      // The initial conversation load marks messages as read once.
      expect(api.readRequests, [56]);

      // Recovered incoming messages should be marked as read once,
      // even though they arrived across multiple pages.
      await Future<void>.delayed(const Duration(milliseconds: 650));

      expect(api.readRequests, [56, 56]);

      expect(
        recovered.messages.map((message) => message.id),
        [1, 2, 3, 4, 5],
      );

      expect(watchCalls, 2);

      expect(
        api.messagesAfterRequests,
        [
          (56, 2, existing.createdAt, existing.id),
          (56, 2, missedMessages[1].createdAt, missedMessages[1].id),
          (56, 2, missedMessages[3].createdAt, missedMessages[3].id),
        ],
      );

      // Reconnection must not reload the original message page.
      expect(api.messageRequests, hasLength(1));

      await bloc.close();
      await firstStream.close();
      await secondStream.close();
    });

    test(
      'does not duplicate messages received through both stream and recovery',
      () async {
        final firstStream = StreamController<ChatStreamEvent>.broadcast();
        final secondStream = StreamController<ChatStreamEvent>.broadcast();

        final existing = makeChatMessage(
          id: 1,
          conversationId: 57,
          message: 'Existing message',
        );

        final incoming = makeChatMessage(
          id: 2,
          conversationId: 57,
          senderId: 52,
          message: 'Message received during recovery',
        );

        final recoveryResponse = Completer<List<ChatMessage>>();
        final recoveryStarted = Completer<void>();

        var watchCalls = 0;

        api.getMyConversationHandler = (_) async =>
            makeConversationPresentation(orderId: 57).conversation;

        api.getMessagesHandler = (_, _, _, _) async => [existing];

        api.watchConversationHandler = (_) {
          watchCalls++;
          return watchCalls == 1 ? firstStream.stream : secondStream.stream;
        };

        api.getMessagesAfterHandler = (_, _, _, _) {
          recoveryStarted.complete();
          return recoveryResponse.future;
        };

        final bloc = ChatBloc(ChatRepository(api: api));

        final loadedFuture = waitForState(
          bloc.stream,
          (state) => state is ChatLoaded,
        );

        bloc.add(
          const ChatEvent.loadRequested(
            orderId: 57,
            currentUserProfileId: 17,
          ),
        );

        await loadedFuture;

        final disconnectedFuture = waitForState(
          bloc.stream,
          (state) => state is ChatLoaded && state.isStreamDisconnected,
        );

        firstStream.addError(StateError('connection lost'));

        await disconnectedFuture;

        bloc.add(const ChatEvent.reconnectRequested());

        // Wait until recovery has started.
        await recoveryStarted.future.timeout(const Duration(seconds: 2));

        // The new stream delivers a message while recovery is still running.
        secondStream.add(
          ChatStreamEvent(
            type: 'message',
            conversationId: 57,
            message: incoming,
          ),
        );

        // The same persisted message is returned by the recovery endpoint.
        recoveryResponse.complete([incoming]);

        final recoveredFuture = waitForState(
          bloc.stream,
          (state) =>
              state is ChatLoaded &&
              state.messages.length == 2 &&
              !state.isStreamDisconnected &&
              !state.isReconnecting,
        );

        final recovered = await recoveredFuture as ChatLoaded;

        expect(
          recovered.messages.map((message) => message.id),
          [1, 2],
        );

        expect(
          recovered.messages.where((message) => message.id == 2),
          hasLength(1),
        );

        expect(watchCalls, 2);
        expect(api.messageRequests, hasLength(1));
        expect(api.messagesAfterRequests, hasLength(1));

        await bloc.close();
        await firstStream.close();
        await secondStream.close();
      },
    );
  });
}
