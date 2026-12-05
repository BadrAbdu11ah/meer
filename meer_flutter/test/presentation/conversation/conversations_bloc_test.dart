import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/conversation/bloc/conversations_bloc.dart';
import 'package:meer_flutter/repository/chat_repository.dart';

import '../../support/chat_test_fakes.dart';

void main() {
  group('ConversationsBloc', () {
    late FakeChatApi api;

    setUp(() {
      api = FakeChatApi();
    });

    test('loads the initial conversation page', () async {
      final conversations = [
        makeConversationPresentation(orderId: 1),
        makeConversationPresentation(orderId: 2, status: 'closed'),
      ];
      api.getMyConversationsHandler = (_, _) async => conversations;
      final bloc = ConversationsBloc(ChatRepository(api: api), pageSize: 2);
      final loadedFuture = waitForState(
        bloc.stream,
        (state) => state is ConversationsLoaded,
      );

      bloc.add(const ConversationsEvent.loadRequested());
      final loaded = await loadedFuture as ConversationsLoaded;

      expect(loaded.conversations, conversations);
      expect(loaded.hasMore, isTrue);
      expect(api.conversationRequests, [(2, 0)]);
      await bloc.close();
    });

    test('represents an empty inbox as a loaded empty state', () async {
      final bloc = ConversationsBloc(ChatRepository(api: api));
      final loadedFuture = waitForState(
        bloc.stream,
        (state) => state is ConversationsLoaded,
      );

      bloc.add(const ConversationsEvent.loadRequested());
      final loaded = await loadedFuture as ConversationsLoaded;

      expect(loaded.conversations, isEmpty);
      expect(loaded.hasMore, isFalse);
      await bloc.close();
    });

    test('emits a failure when the initial page request fails', () async {
      api.getMyConversationsHandler = (_, _) =>
          Future.error(StateError('offline'));
      final bloc = ConversationsBloc(ChatRepository(api: api));
      final errorFuture = waitForState(
        bloc.stream,
        (state) => state is ConversationsError,
      );

      bloc.add(const ConversationsEvent.loadRequested());
      final error = await errorFuture as ConversationsError;

      expect(error.message, contains('تعذر تحميل المحادثات'));
      await bloc.close();
    });

    test('refresh replaces the list and resets the page offset', () async {
      final initial = [makeConversationPresentation(orderId: 1)];
      final refreshed = [
        makeConversationPresentation(orderId: 2),
        makeConversationPresentation(orderId: 3),
      ];
      var request = 0;
      api.getMyConversationsHandler = (_, _) async =>
          request++ == 0 ? initial : refreshed;
      final bloc = ConversationsBloc(ChatRepository(api: api), pageSize: 2);
      final firstLoaded = waitForState(
        bloc.stream,
        (state) => state is ConversationsLoaded,
      );

      bloc.add(const ConversationsEvent.loadRequested());
      await firstLoaded;

      final refreshedLoaded = waitForState(
        bloc.stream,
        (state) =>
            state is ConversationsLoaded &&
            state.conversations.length == 2 &&
            state.conversations.first.conversation.orderId == 2,
      );
      bloc.add(const ConversationsEvent.refreshRequested());
      final loaded = await refreshedLoaded as ConversationsLoaded;

      expect(loaded.conversations, refreshed);
      expect(api.conversationRequests, [(2, 0), (2, 0)]);
      await bloc.close();
    });

    test('appends pages without duplicate conversations', () async {
      final firstPage = [
        makeConversationPresentation(orderId: 1),
        makeConversationPresentation(orderId: 2),
      ];
      final secondPage = [
        makeConversationPresentation(orderId: 2),
        makeConversationPresentation(orderId: 3, status: 'closed'),
      ];
      api.getMyConversationsHandler = (_, offset) async =>
          offset == 0 ? firstPage : secondPage;
      final bloc = ConversationsBloc(ChatRepository(api: api), pageSize: 2);
      final firstLoaded = waitForState(
        bloc.stream,
        (state) => state is ConversationsLoaded,
      );

      bloc.add(const ConversationsEvent.loadRequested());
      await firstLoaded;

      final appended = waitForState(
        bloc.stream,
        (state) =>
            state is ConversationsLoaded &&
            state.conversations.length == 3 &&
            !state.isLoadingMore,
      );
      bloc.add(const ConversationsEvent.loadMoreRequested());
      final loaded = await appended as ConversationsLoaded;

      expect(
        loaded.conversations.map((item) => item.conversation.orderId).toList(),
        [1, 2, 3],
      );
      expect(loaded.conversations.last.conversation.status, 'closed');
      expect(api.conversationRequests, [(2, 0), (2, 2)]);
      await bloc.close();
    });

    test('ignores overlapping page requests', () async {
      final secondPage = Completer<List<ConversationPresentation>>();
      final pageStarted = Completer<void>();
      final firstPage = [
        makeConversationPresentation(orderId: 1),
        makeConversationPresentation(orderId: 2),
      ];
      api.getMyConversationsHandler = (_, offset) {
        if (offset == 0) return Future.value(firstPage);
        if (!pageStarted.isCompleted) pageStarted.complete();
        return secondPage.future;
      };
      final bloc = ConversationsBloc(ChatRepository(api: api), pageSize: 2);
      final firstLoaded = waitForState(
        bloc.stream,
        (state) => state is ConversationsLoaded,
      );

      bloc.add(const ConversationsEvent.loadRequested());
      await firstLoaded;

      bloc.add(const ConversationsEvent.loadMoreRequested());
      await pageStarted.future;
      bloc.add(const ConversationsEvent.loadMoreRequested());
      await Future<void>.delayed(Duration.zero);

      expect(api.conversationRequests, [(2, 0), (2, 2)]);
      secondPage.complete([makeConversationPresentation(orderId: 3)]);
      await waitForState(
        bloc.stream,
        (state) =>
            state is ConversationsLoaded &&
            state.conversations.length == 3 &&
            !state.isLoadingMore,
      );
      await bloc.close();
    });

    test('does not request another page when hasMore is false', () async {
      api.getMyConversationsHandler = (_, _) async => [
        makeConversationPresentation(orderId: 1),
      ];
      final bloc = ConversationsBloc(ChatRepository(api: api), pageSize: 2);
      final loadedFuture = waitForState(
        bloc.stream,
        (state) => state is ConversationsLoaded,
      );

      bloc.add(const ConversationsEvent.loadRequested());
      await loadedFuture;
      bloc.add(const ConversationsEvent.loadMoreRequested());
      await Future<void>.delayed(Duration.zero);

      expect(api.conversationRequests, [(2, 0)]);
      await bloc.close();
    });

    test('preserves loaded conversations when refresh fails', () async {
      final initial = [makeConversationPresentation(orderId: 1)];
      var request = 0;
      api.getMyConversationsHandler = (_, _) {
        request++;
        if (request == 1) return Future.value(initial);
        return Future.error(StateError('refresh failed'));
      };
      final bloc = ConversationsBloc(ChatRepository(api: api));
      final initialLoaded = waitForState(
        bloc.stream,
        (state) => state is ConversationsLoaded,
      );

      bloc.add(const ConversationsEvent.loadRequested());
      await initialLoaded;
      final refreshed = waitForState(
        bloc.stream,
        (state) =>
            state is ConversationsLoaded &&
            !state.isRefreshing &&
            state.error != null,
      );

      bloc.add(const ConversationsEvent.refreshRequested());
      final loaded = await refreshed as ConversationsLoaded;

      expect(loaded.conversations, initial);
      expect(loaded.error, contains('تعذر تحميل المحادثات'));
      await bloc.close();
    });
  });
}
