import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/chat/bloc/chat_bloc.dart';
import 'package:meer_flutter/presentation/chat/screen/chat_screen.dart';
import 'package:meer_flutter/presentation/chat/view/widgets/chat_message_bubble.dart';
import 'package:meer_flutter/repository/chat_repository.dart';

import '../../support/chat_test_fakes.dart';

void main() {
  group('ChatScreen', () {
    late FakeChatApi api;

    setUp(() {
      api = FakeChatApi();
    });

    testWidgets('shows an initial loading indicator', (tester) async {
      final conversation = Completer<OrderConversation>();
      api.getMyConversationHandler = (_) => conversation.future;
      final bloc = _createBloc(api);

      await tester.pumpWidget(_app(_screen(bloc)));
      await tester.pump();

      expect(
        find.byKey(const ValueKey('chat-initial-progress')),
        findsOneWidget,
      );

      conversation.complete(
        makeConversationPresentation(orderId: 41).conversation,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('chat-message-input')), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('shows an initial error and retries the requested order', (
      tester,
    ) async {
      var requests = 0;
      api.getMyConversationHandler = (orderId) async {
        requests++;
        if (requests == 1) throw StateError('unavailable');
        return makeConversationPresentation(orderId: orderId).conversation;
      };
      final bloc = _createBloc(api);

      await _pumpScreen(tester, bloc);
      expect(find.text('تعذر تحميل المحادثة'), findsOneWidget);
      expect(find.textContaining('unavailable'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('chat-retry')));
      await tester.pumpAndSettle();

      expect(requests, 2);
      expect(find.byKey(const ValueKey('chat-message-input')), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('shows the order number in the header', (tester) async {
      api.getMyConversationHandler = (_) async =>
          makeConversationPresentation(orderId: 812).conversation;
      final bloc = _createBloc(api);

      await _pumpScreen(tester, bloc, orderId: 812);

      expect(find.text('المحادثة'), findsOneWidget);
      expect(find.text('طلب رقم #812'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('shows an empty state for a conversation without messages', (
      tester,
    ) async {
      api.getMessagesHandler = (_, _, _, _) async => [];
      final bloc = _createBloc(api);

      await _pumpScreen(tester, bloc);

      expect(find.text('ابدأ المحادثة بإرسال رسالتك الأولى'), findsOneWidget);
      expect(find.byKey(const ValueKey('chat-message-input')), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('shows messages chronologically with local timestamps', (
      tester,
    ) async {
      api.getMessagesHandler = (_, _, _, _) async => [
        makeChatMessage(
          id: 1,
          conversationId: 41,
          message: 'الرسالة الأقدم',
          createdAt: DateTime(2026, 1, 1, 9, 10),
        ),
        makeChatMessage(
          id: 2,
          conversationId: 41,
          message: 'الرسالة الأحدث',
          createdAt: DateTime(2026, 1, 1, 9, 15),
        ),
      ];
      final bloc = _createBloc(api);

      await _pumpScreen(tester, bloc);

      final olderPosition = tester.getTopLeft(find.text('الرسالة الأقدم'));
      final newerPosition = tester.getTopLeft(find.text('الرسالة الأحدث'));
      expect(olderPosition.dy, lessThan(newerPosition.dy));
      expect(
        find.byKey(const ValueKey('chat-message-time-1')),
        findsOneWidget,
      );
      expect(
        (tester.widget<Text>(
          find.byKey(const ValueKey('chat-message-time-1')),
        )).data,
        isNotEmpty,
      );
      await _unmount(tester);
    });

    testWidgets('distinguishes message ownership using the profile ID', (
      tester,
    ) async {
      api.getMessagesHandler = (_, _, _, _) async => [
        makeChatMessage(
          id: 1,
          conversationId: 41,
          senderId: 52,
          message: 'رسالة واردة',
        ),
        makeChatMessage(
          id: 2,
          conversationId: 41,
          senderId: 17,
          message: 'رسالة صادرة',
        ),
      ];
      final bloc = _createBloc(api);

      await _pumpScreen(tester, bloc, currentUserProfileId: 17);

      final incoming = tester.widget<ChatMessageBubble>(
        find.byKey(const ValueKey('chat-message-1')),
      );
      final outgoing = tester.widget<ChatMessageBubble>(
        find.byKey(const ValueKey('chat-message-2')),
      );
      expect(incoming.isOutgoing, isFalse);
      expect(outgoing.isOutgoing, isTrue);
      await _unmount(tester);
    });

    testWidgets('lays out long Arabic messages without overflow', (
      tester,
    ) async {
      final longText = 'رسالة عربية طويلة جدًا ' * 50;
      api.getMessagesHandler = (_, _, _, _) async => [
        makeChatMessage(
          id: 3,
          conversationId: 41,
          senderId: 17,
          message: longText,
        ),
      ];
      final bloc = _createBloc(api);

      await _pumpScreen(tester, bloc);

      expect(find.text(longText), findsOneWidget);
      final input = tester.widget<TextField>(
        find.byKey(const ValueKey('chat-message-input')),
      );
      expect(input.textDirection, TextDirection.rtl);
      expect(
        Directionality.of(
          tester.element(find.byKey(const ValueKey('chat-message-input'))),
        ),
        TextDirection.rtl,
      );
      expect(tester.takeException(), isNull);
      await _unmount(tester);
    });

    testWidgets('starts at the latest message and preserves the reading '
        'position when loading older messages', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final initialMessages = List.generate(
        20,
        (index) => makeChatMessage(
          id: index + 21,
          conversationId: 41,
          senderId: 52,
          message: 'رسالة طويلة رقم $index ${'تفاصيل ' * 8}',
        ),
      );
      final olderMessages = List.generate(
        10,
        (index) => makeChatMessage(
          id: index + 1,
          conversationId: 41,
          senderId: 52,
          message: 'رسالة أقدم رقم $index ${'تفاصيل ' * 8}',
        ),
      );
      final olderPage = Completer<List<ChatMessage>>();
      final olderPageStarted = Completer<void>();
      api.getMessagesHandler = (_, _, cursorCreatedAt, cursorMessageId) {
        if (cursorCreatedAt == null && cursorMessageId == null) {
          return Future.value(initialMessages);
        }
        olderPageStarted.complete();
        return olderPage.future;
      };
      final bloc = _createBloc(api, pageSize: 20);

      await _pumpScreen(tester, bloc);

      final list = tester.widget<ListView>(
        find.byKey(const ValueKey('chat-message-list')),
      );
      final controller = list.controller!;
      expect(controller.offset, controller.position.maxScrollExtent);
      expect(controller.position.maxScrollExtent, greaterThan(300));

      final anchorFinder = find.byKey(const ValueKey('chat-message-21'));
      controller.jumpTo(0);
      await tester.pump();
      final anchorTopBefore = tester.getTopLeft(anchorFinder).dy;
      await olderPageStarted.future.timeout(const Duration(seconds: 2));
      await tester.pump();

      expect(anchorFinder, findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('chat-older-loading')),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );

      olderPage.complete(olderMessages);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(bloc.state, isA<ChatLoaded>());
      expect((bloc.state as ChatLoaded).isLoadingOlder, isFalse);
      await tester.pump();

      expect(tester.getTopLeft(anchorFinder).dy, closeTo(anchorTopBefore, 2));
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('chat-older-loading')),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsNothing,
      );
      expect(api.messageRequests, hasLength(2));
      await _unmount(tester);
    });

    testWidgets('preserves scrolling performed while an older page loads', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final initialMessages = List.generate(
        20,
        (index) => makeChatMessage(
          id: index + 21,
          conversationId: 41,
          senderId: 52,
          message: 'رسالة طويلة رقم $index ${'تفاصيل ' * 8}',
        ),
      );
      final olderMessages = List.generate(
        10,
        (index) => makeChatMessage(
          id: index + 1,
          conversationId: 41,
          senderId: 52,
          message: 'رسالة أقدم رقم $index ${'تفاصيل ' * 8}',
        ),
      );
      final olderPage = Completer<List<ChatMessage>>();
      final olderPageStarted = Completer<void>();
      api.getMessagesHandler = (_, _, cursorCreatedAt, cursorMessageId) {
        if (cursorCreatedAt == null && cursorMessageId == null) {
          return Future.value(initialMessages);
        }
        olderPageStarted.complete();
        return olderPage.future;
      };
      final bloc = _createBloc(api, pageSize: 20);

      await _pumpScreen(tester, bloc);

      final list = tester.widget<ListView>(
        find.byKey(const ValueKey('chat-message-list')),
      );
      final controller = list.controller!;
      final anchorFinder = find.byKey(const ValueKey('chat-message-21'));

      controller.jumpTo(0);
      await tester.pump();
      await olderPageStarted.future.timeout(const Duration(seconds: 2));
      await tester.pump();

      controller.jumpTo(120);
      await tester.pump();
      final readingPositionBeforeInsert = tester.getTopLeft(anchorFinder).dy;

      olderPage.complete(olderMessages);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect((bloc.state as ChatLoaded).isLoadingOlder, isFalse);
      await tester.pump();
      await tester.pump();

      expect(
        tester.getTopLeft(anchorFinder).dy,
        closeTo(readingPositionBeforeInsert, 2),
      );
      await _unmount(tester);
    });

    testWidgets('keeps new stream messages visible without duplicating them', (
      tester,
    ) async {
      final stream = StreamController<ChatStreamEvent>.broadcast();
      api.getMessagesHandler = (_, _, _, _) async => [
        makeChatMessage(
          id: 1,
          conversationId: 41,
          senderId: 52,
          message: 'رسالة سابقة',
        ),
      ];
      api.watchConversationHandler = (_) => stream.stream;
      final bloc = _createBloc(api);

      await _pumpScreen(tester, bloc);
      final incoming = makeChatMessage(
        id: 2,
        conversationId: 41,
        senderId: 52,
        message: 'رسالة وصلت الآن',
      );
      final received = waitForState(
        bloc.stream,
        (state) => state is ChatLoaded && state.messages.length == 2,
      );
      final event = ChatStreamEvent(
        type: 'message',
        conversationId: 41,
        message: incoming,
      );
      stream
        ..add(event)
        ..add(event);
      await received;
      await tester.pumpAndSettle();

      expect(find.text('رسالة وصلت الآن'), findsOneWidget);
      expect(find.byKey(const ValueKey('chat-message-2')), findsOneWidget);
      await _unmount(tester);
      await stream.close();
    });

    testWidgets('scrolls to an incoming message when near the bottom', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final messages = List.generate(
        24,
        (index) => makeChatMessage(
          id: index + 1,
          conversationId: 41,
          senderId: 52,
          message: 'رسالة رقم $index ${'تفاصيل ' * 8}',
        ),
      );
      final stream = StreamController<ChatStreamEvent>.broadcast();
      api.getMessagesHandler = (_, _, _, _) async => messages;
      api.watchConversationHandler = (_) => stream.stream;
      final bloc = _createBloc(api, pageSize: 30);

      await _pumpScreen(tester, bloc);
      final list = tester.widget<ListView>(
        find.byKey(const ValueKey('chat-message-list')),
      );
      final controller = list.controller!;
      expect(controller.offset, controller.position.maxScrollExtent);

      final received = waitForState(
        bloc.stream,
        (state) => state is ChatLoaded && state.messages.length == 25,
      );
      stream.add(
        ChatStreamEvent(
          type: 'message',
          conversationId: 41,
          message: makeChatMessage(
            id: 25,
            conversationId: 41,
            senderId: 52,
            message: 'آخر رسالة',
          ),
        ),
      );
      await received;
      await tester.pumpAndSettle();

      expect(controller.offset, controller.position.maxScrollExtent);
      await _unmount(tester);
      await stream.close();
    });

    testWidgets('does not pull the reader to the bottom for a new message', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final messages = List.generate(
        30,
        (index) => makeChatMessage(
          id: index + 1,
          conversationId: 41,
          senderId: 52,
          message: 'رسالة رقم $index ${'تفاصيل ' * 8}',
        ),
      );
      final stream = StreamController<ChatStreamEvent>.broadcast();
      api.getMessagesHandler = (_, _, _, _) async => messages;
      api.watchConversationHandler = (_) => stream.stream;
      final bloc = _createBloc(api, pageSize: 40);

      await _pumpScreen(tester, bloc);
      final list = tester.widget<ListView>(
        find.byKey(const ValueKey('chat-message-list')),
      );
      final controller = list.controller!;
      final previousOffset = controller.position.maxScrollExtent - 260;
      controller.jumpTo(previousOffset);
      await tester.pump();
      final preservedOffset = controller.offset;

      final received = waitForState(
        bloc.stream,
        (state) => state is ChatLoaded && state.messages.length == 31,
      );
      stream.add(
        ChatStreamEvent(
          type: 'message',
          conversationId: 41,
          message: makeChatMessage(
            id: 31,
            conversationId: 41,
            senderId: 52,
            message: 'رسالة جديدة',
          ),
        ),
      );
      await received;
      await tester.pumpAndSettle();

      expect(controller.offset, closeTo(preservedOffset, 1));
      await _unmount(tester);
      await stream.close();
    });

    testWidgets('accepts text and sends it through ChatBloc', (tester) async {
      ChatMessage? sentMessage;
      api.sendMessageHandler = (orderId, message) async {
        sentMessage = makeChatMessage(
          id: 2,
          conversationId: orderId,
          senderId: 17,
          message: message,
        );
        return sentMessage!;
      };
      final bloc = _createBloc(api);

      await _pumpScreen(tester, bloc);
      final input = find.byKey(const ValueKey('chat-message-input'));
      await tester.enterText(input, 'مرحبًا بك');
      await tester.pump();
      expect(tester.widget<TextField>(input).controller!.text, 'مرحبًا بك');
      await tester.tap(find.byKey(const ValueKey('chat-send-button')));
      await tester.pumpAndSettle();

      expect(api.sentMessages, [(41, 'مرحبًا بك')]);
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
      expect(find.text('مرحبًا بك'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('disables empty and whitespace-only submissions', (
      tester,
    ) async {
      final bloc = _createBloc(api);

      await _pumpScreen(tester, bloc);
      final sendButton = find.byKey(const ValueKey('chat-send-button'));
      expect(tester.widget<IconButton>(sendButton).onPressed, isNull);

      await tester.enterText(
        find.byKey(const ValueKey('chat-message-input')),
        '   \n\t',
      );
      await tester.pump();
      expect(tester.widget<IconButton>(sendButton).onPressed, isNull);
      await tester.tap(sendButton);
      await tester.pump();

      expect(api.sentMessages, isEmpty);
      await _unmount(tester);
    });

    testWidgets('limits sent text to 2000 characters', (tester) async {
      api.sendMessageHandler = (orderId, message) async => makeChatMessage(
        id: 2,
        conversationId: orderId,
        senderId: 17,
        message: message,
      );
      final bloc = _createBloc(api);

      await _pumpScreen(tester, bloc);
      final input = find.byKey(const ValueKey('chat-message-input'));
      await tester.enterText(input, 'a' * 2001);
      await tester.pump();
      expect(tester.widget<TextField>(input).controller!.text, hasLength(2000));
      await tester.tap(find.byKey(const ValueKey('chat-send-button')));
      await tester.pumpAndSettle();

      expect(api.sentMessages.single.$2, hasLength(2000));
      await _unmount(tester);
    });

    testWidgets('shows sending progress and disables duplicate sends', (
      tester,
    ) async {
      final response = Completer<ChatMessage>();
      api.sendMessageHandler = (_, _) => response.future;
      final bloc = _createBloc(api);

      await _pumpScreen(tester, bloc);
      await tester.enterText(
        find.byKey(const ValueKey('chat-message-input')),
        'رسالة قيد الإرسال',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('chat-send-button')));
      await tester.pump();
      await tester.pump();

      final sendButton = find.byKey(const ValueKey('chat-send-button'));
      expect(
        find.descendant(
          of: sendButton,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(tester.widget<IconButton>(sendButton).onPressed, isNull);
      expect(api.sentMessages, hasLength(1));

      response.complete(
        makeChatMessage(
          id: 2,
          conversationId: 41,
          senderId: 17,
          message: 'رسالة قيد الإرسال',
        ),
      );
      await tester.pumpAndSettle();
      await _unmount(tester);
    });

    testWidgets('keeps the input when sending fails', (tester) async {
      api.sendMessageHandler = (_, _) => Future.error(StateError('offline'));
      final bloc = _createBloc(api);

      await _pumpScreen(tester, bloc);
      final input = find.byKey(const ValueKey('chat-message-input'));
      await tester.enterText(input, 'احتفظ بهذا النص');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('chat-send-button')));
      await tester.pumpAndSettle();

      expect(
        tester.widget<TextField>(input).controller!.text,
        'احتفظ بهذا النص',
      );
      expect(find.byKey(const ValueKey('chat-inline-error')), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('hides the composer but keeps closed messages readable', (
      tester,
    ) async {
      api.getMyConversationHandler = (_) async => makeConversationPresentation(
        orderId: 41,
        status: 'closed',
      ).conversation;
      api.getMessagesHandler = (_, _, _, _) async => [
        makeChatMessage(
          id: 1,
          conversationId: 41,
          senderId: 52,
          message: 'رسالة سابقة للقراءة',
        ),
      ];
      final bloc = _createBloc(api);

      await _pumpScreen(tester, bloc);

      expect(find.byKey(const ValueKey('chat-closed-banner')), findsOneWidget);
      expect(
        find.text('انتهت هذه المحادثة، يمكنك الاطلاع على الرسائل السابقة فقط.'),
        findsOneWidget,
      );
      expect(find.text('رسالة سابقة للقراءة'), findsOneWidget);
      expect(find.byKey(const ValueKey('chat-message-input')), findsNothing);
      await _unmount(tester);
    });

    testWidgets('updates to read-only when a closed event arrives', (
      tester,
    ) async {
      final stream = StreamController<ChatStreamEvent>.broadcast();
      api.getMessagesHandler = (_, _, _, _) async => [
        makeChatMessage(
          id: 1,
          conversationId: 41,
          senderId: 52,
          message: 'رسالة قبل إغلاق المحادثة',
        ),
      ];
      api.watchConversationHandler = (_) => stream.stream;
      final bloc = _createBloc(api);

      await _pumpScreen(tester, bloc);
      final closed = waitForState(
        bloc.stream,
        (state) => state is ChatLoaded && state.isClosed,
      );
      stream.add(
        ChatStreamEvent(
          type: 'closed',
          conversationId: 41,
          closedAt: DateTime.utc(2026, 1, 2),
        ),
      );
      await closed;
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('chat-closed-banner')), findsOneWidget);
      expect(find.byKey(const ValueKey('chat-message-input')), findsNothing);
      expect(find.text('رسالة قبل إغلاق المحادثة'), findsOneWidget);
      await _unmount(tester);
      await stream.close();
    });

    testWidgets('shows loaded errors without replacing the message history', (
      tester,
    ) async {
      final stream = StreamController<ChatStreamEvent>.broadcast();
      api.getMessagesHandler = (_, _, _, _) async => [
        makeChatMessage(
          id: 1,
          conversationId: 41,
          senderId: 52,
          message: 'رسالة محفوظة',
        ),
      ];
      api.watchConversationHandler = (_) => stream.stream;
      final bloc = _createBloc(api);

      await _pumpScreen(tester, bloc);
      final failed = waitForState(
        bloc.stream,
        (state) => state is ChatLoaded && state.error != null,
      );
      stream.addError(StateError('stream disconnected'));
      await failed;
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('chat-inline-error')), findsOneWidget);
      expect(find.text('رسالة محفوظة'), findsOneWidget);
      await _unmount(tester);
      await stream.close();
    });
  });
}

ChatBloc _createBloc(FakeChatApi api, {int pageSize = 30}) {
  api.getMyConversationHandler ??= (orderId) async =>
      makeConversationPresentation(orderId: orderId).conversation;
  api.getMessagesHandler ??= (_, _, _, _) async => [];
  return ChatBloc(ChatRepository(api: api), pageSize: pageSize);
}

ChatScreen _screen(
  ChatBloc bloc, {
  int orderId = 41,
  int currentUserProfileId = 17,
}) {
  return ChatScreen(
    orderId: orderId,
    currentUserProfileId: currentUserProfileId,
    bloc: bloc,
  );
}

Widget _app(Widget child) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: child,
  );
}

Future<void> _pumpScreen(
  WidgetTester tester,
  ChatBloc bloc, {
  int orderId = 41,
  int currentUserProfileId = 17,
}) async {
  await tester.pumpWidget(
    _app(
      _screen(
        bloc,
        orderId: orderId,
        currentUserProfileId: currentUserProfileId,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}
