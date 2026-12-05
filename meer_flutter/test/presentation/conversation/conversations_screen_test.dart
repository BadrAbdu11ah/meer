import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/conversation/bloc/conversations_bloc.dart';
import 'package:meer_flutter/presentation/conversation/screen/conversations_screen.dart';
import 'package:meer_flutter/repository/chat_repository.dart';

import '../../support/chat_test_fakes.dart';

void main() {
  group('ConversationsScreen', () {
    late FakeChatApi api;

    setUp(() {
      api = FakeChatApi();
    });

    testWidgets('shows initial loading while the first page is pending', (
      tester,
    ) async {
      final response = Completer<List<ConversationPresentation>>();
      api.getMyConversationsHandler = (_, _) => response.future;
      final bloc = _createBloc(api);

      await _pumpScreen(tester, bloc);
      await tester.pump();

      expect(
        find.byKey(const ValueKey('conversations-initial-progress')),
        findsOneWidget,
      );

      response.complete([]);
      await tester.pumpAndSettle();
      expect(find.text('لا توجد محادثات حتى الآن'), findsOneWidget);
    });

    testWidgets('displays loaded conversations in a scrollable list', (
      tester,
    ) async {
      api.getMyConversationsHandler = (_, _) async => [
        _presentation(orderId: 1),
        _presentation(orderId: 2),
      ];

      await _pumpScreen(tester, _createBloc(api));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('conversation-tile-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('conversation-tile-2')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('conversations-scroll-view')),
        findsOneWidget,
      );
    });

    testWidgets('displays the participant name', (tester) async {
      api.getMyConversationsHandler = (_, _) async => [
        _presentation(orderId: 3, name: 'أسرة التمر'),
      ];

      await _pumpScreen(tester, _createBloc(api));
      await tester.pumpAndSettle();

      expect(find.text('أسرة التمر'), findsOneWidget);
    });

    testWidgets('displays the latest message preview', (tester) async {
      api.getMyConversationsHandler = (_, _) async => [
        _presentation(orderId: 4, preview: 'وصل طلبك، شكرًا لك'),
      ];

      await _pumpScreen(tester, _createBloc(api));
      await tester.pumpAndSettle();

      expect(find.text('وصل طلبك، شكرًا لك'), findsOneWidget);
    });

    testWidgets('shows an unread-count badge when the count is positive', (
      tester,
    ) async {
      api.getMyConversationsHandler = (_, _) async => [
        _presentation(orderId: 5, unreadCount: 3),
      ];

      await _pumpScreen(tester, _createBloc(api));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('unread-count-5')),
        findsOneWidget,
      );
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('hides the unread-count badge when the count is zero', (
      tester,
    ) async {
      api.getMyConversationsHandler = (_, _) async => [
        _presentation(orderId: 6, unreadCount: 0),
      ];

      await _pumpScreen(tester, _createBloc(api));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('unread-count-6')), findsNothing);
    });

    testWidgets('the all filter includes active and closed conversations', (
      tester,
    ) async {
      api.getMyConversationsHandler = (_, _) async => [
        _presentation(orderId: 7),
        _presentation(orderId: 8, status: 'closed'),
      ];

      await _pumpScreen(tester, _createBloc(api, pageSize: 5));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('conversations-filter-all')),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('conversation-tile-7')), findsOneWidget);
      expect(find.byKey(const ValueKey('conversation-tile-8')), findsOneWidget);
    });

    testWidgets('the active filter excludes closed conversations', (
      tester,
    ) async {
      api.getMyConversationsHandler = (_, _) async => [
        _presentation(orderId: 9),
        _presentation(orderId: 10, status: 'closed'),
        _presentation(orderId: 11, status: 'archived'),
      ];

      await _pumpScreen(tester, _createBloc(api, pageSize: 5));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('conversations-filter-active')),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('conversation-tile-9')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('conversation-tile-10')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('conversation-tile-11')),
        findsNothing,
      );
    });

    testWidgets(
      'the closed filter shows closed conversations and their label',
      (
        tester,
      ) async {
        api.getMyConversationsHandler = (_, _) async => [
          _presentation(orderId: 11),
          _presentation(orderId: 12, status: 'closed'),
        ];

        await _pumpScreen(tester, _createBloc(api, pageSize: 5));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('conversations-filter-closed')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('conversation-tile-11')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('conversation-tile-12')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('conversation-tile-12')),
            matching: find.text('مغلقة'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('shows the empty inbox state when there are no conversations', (
      tester,
    ) async {
      api.getMyConversationsHandler = (_, _) async => [];

      await _pumpScreen(tester, _createBloc(api));
      await tester.pumpAndSettle();

      expect(find.text('لا توجد محادثات حتى الآن'), findsOneWidget);
    });

    testWidgets(
      'shows a filter-specific empty state when all pages are loaded',
      (
        tester,
      ) async {
        api.getMyConversationsHandler = (_, _) async => [
          _presentation(orderId: 13),
        ];

        await _pumpScreen(tester, _createBloc(api, pageSize: 5));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('conversations-filter-closed')),
        );
        await tester.pumpAndSettle();

        expect(find.text('لا توجد محادثات مغلقة'), findsOneWidget);
        expect(find.text('لا توجد محادثات حتى الآن'), findsNothing);
      },
    );

    testWidgets('offers loading more when the filter has no current matches', (
      tester,
    ) async {
      final nextPage = Completer<List<ConversationPresentation>>();
      var pageRequests = 0;
      api.getMyConversationsHandler = (_, _) {
        pageRequests++;
        if (pageRequests == 1) {
          return Future.value([
            _presentation(orderId: 14),
            _presentation(orderId: 15),
          ]);
        }
        return nextPage.future;
      };

      await _pumpScreen(tester, _createBloc(api, pageSize: 2));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('conversations-filter-closed')),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('لا توجد محادثات مطابقة في الصفحات المحمّلة'),
        findsOneWidget,
      );
      expect(find.text('لا توجد محادثات حتى الآن'), findsNothing);
      expect(
        find.byKey(const ValueKey('conversations-load-more')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey('conversations-load-more')),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('conversations-pagination-spinner')),
        findsOneWidget,
      );

      nextPage.complete([_presentation(orderId: 16, status: 'closed')]);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('conversation-tile-16')),
        findsOneWidget,
      );
    });

    testWidgets('pulling down refreshes the first page', (tester) async {
      var pageRequests = 0;
      api.getMyConversationsHandler = (_, _) async {
        pageRequests++;
        return [
          _presentation(orderId: pageRequests == 1 ? 17 : 18),
        ];
      };

      await _pumpScreen(tester, _createBloc(api, pageSize: 5));
      await tester.pumpAndSettle();

      await tester.drag(
        find.byKey(const ValueKey('conversations-scroll-view')),
        const Offset(0, 400),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(api.conversationRequests, [(5, 0), (5, 0)]);
      expect(
        find.byKey(const ValueKey('conversation-tile-18')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('conversation-tile-17')), findsNothing);
    });

    testWidgets('loads another page from the load-more action', (tester) async {
      api.getMyConversationsHandler = (_, offset) async {
        return offset == 0
            ? [
                _presentation(orderId: 19),
                _presentation(orderId: 20),
              ]
            : [_presentation(orderId: 21)];
      };

      await _pumpScreen(tester, _createBloc(api, pageSize: 2));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('conversations-load-more')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('conversation-tile-21')),
        findsOneWidget,
      );
      expect(api.conversationRequests, [(2, 0), (2, 2)]);
    });

    testWidgets('shows pagination progress while another page is pending', (
      tester,
    ) async {
      final nextPage = Completer<List<ConversationPresentation>>();
      api.getMyConversationsHandler = (_, offset) {
        if (offset == 0) {
          return Future.value([
            _presentation(orderId: 22),
            _presentation(orderId: 23),
          ]);
        }
        return nextPage.future;
      };

      await _pumpScreen(tester, _createBloc(api, pageSize: 2));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('conversations-load-more')),
      );
      await tester.pump();

      expect(
        find.byKey(const ValueKey('conversations-pagination-spinner')),
        findsOneWidget,
      );

      nextPage.complete([_presentation(orderId: 24)]);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('conversations-pagination-spinner')),
        findsNothing,
      );
    });

    testWidgets('shows an error and retries the initial load', (tester) async {
      var request = 0;
      api.getMyConversationsHandler = (_, _) {
        request++;
        if (request == 1) return Future.error(StateError('offline'));
        return Future.value([_presentation(orderId: 25)]);
      };

      await _pumpScreen(tester, _createBloc(api));
      await tester.pumpAndSettle();

      expect(find.text('تعذر تحميل المحادثات'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('conversations-retry')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey('conversations-retry')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('conversation-tile-25')),
        findsOneWidget,
      );
    });

    testWidgets('handles long Arabic text in RTL without overflow', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(320, 800)
        ..devicePixelRatio = 1;
      addTearDown(() {
        tester.view
          ..resetPhysicalSize()
          ..resetDevicePixelRatio();
      });

      final longName = 'أسرة تجريبية ذات اسم عربي طويل جدًا ' * 4;
      final longPreview = 'هذه معاينة رسالة طويلة باللغة العربية ' * 8;
      api.getMyConversationsHandler = (_, _) async => [
        _presentation(
          orderId: 26,
          name: longName,
          preview: longPreview,
        ),
      ];

      await _pumpScreen(tester, _createBloc(api));
      await tester.pumpAndSettle();

      final listContext = tester.element(
        find.byKey(const ValueKey('conversations-scroll-view')),
      );
      expect(Directionality.of(listContext), TextDirection.rtl);
      expect(tester.takeException(), isNull);
    });

    testWidgets('forwards a tap only when a callback is provided', (
      tester,
    ) async {
      final presentation = _presentation(orderId: 27);
      api.getMyConversationsHandler = (_, _) async => [presentation];
      ConversationPresentation? tapped;

      await _pumpScreen(
        tester,
        _createBloc(api),
        onConversationTap: (conversation) => tapped = conversation,
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('conversation-tile-27')),
      );

      expect(tapped, same(presentation));
    });
  });
}

ConversationsBloc _createBloc(
  FakeChatApi api, {
  int pageSize = 20,
}) {
  return ConversationsBloc(
    ChatRepository(api: api),
    pageSize: pageSize,
  );
}

Future<void> _pumpScreen(
  WidgetTester tester,
  ConversationsBloc bloc, {
  ValueChanged<ConversationPresentation>? onConversationTap,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: ConversationsScreen(
        bloc: bloc,
        onConversationTap: onConversationTap,
      ),
    ),
  );
}

ConversationPresentation _presentation({
  required int orderId,
  String status = 'open',
  String name = 'مشارك تجريبي',
  String? preview,
  int unreadCount = 0,
}) {
  final base = makeConversationPresentation(
    orderId: orderId,
    status: status,
    unreadCount: unreadCount,
  );
  final latestMessage = preview == null
      ? null
      : makeChatMessage(
          id: orderId + 1000,
          conversationId: orderId,
          message: preview,
        );

  return base.copyWith(
    otherParticipantName: name,
    latestMessage: latestMessage,
  );
}
