import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/constant/app_route.dart';
import 'package:meer_flutter/core/routes/app_navigator.dart';
import 'package:meer_flutter/core/routes/chat_route_arguments.dart';
import 'package:meer_flutter/core/routes/main_screen_route_arguments.dart';
import 'package:meer_flutter/core/routes/order_details_route_arguments.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';
import 'package:meer_flutter/core/services/notification_navigation_service.dart';
import 'package:meer_flutter/core/services/notification_service.dart';
import 'package:meer_flutter/repository/seller_repository.dart';

void main() {
  late _FakeNotificationTapSource tapSource;
  late _AuthChanges authChanges;
  late _FakeSellerRepository sellerRepository;
  late CurrentUserProfileStore profileStore;
  late NotificationNavigationService service;
  late List<(String?, Object?)> pushedRoutes;

  setUp(() {
    tapSource = _FakeNotificationTapSource();
    authChanges = _AuthChanges()..isAuthenticated = true;
    sellerRepository = _FakeSellerRepository();
    profileStore = CurrentUserProfileStore(
      sellerRepository,
      authChanges,
      () => authChanges.isAuthenticated,
    )..setProfile(_profile(id: 903));

    service = NotificationNavigationService(
      notificationService: tapSource,
      profileStore: profileStore,
      isAuthenticated: () => authChanges.isAuthenticated,
      authInfoListenable: authChanges,
    );

    pushedRoutes = [];
  });

  tearDown(() async {
    await service.dispose();
    await tapSource.dispose();
    profileStore.dispose();
    authChanges.dispose();
  });

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: appNavigatorKey,
        onGenerateRoute: (settings) {
          pushedRoutes.add((settings.name, settings.arguments));
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => Scaffold(body: Text(settings.name ?? '')),
          );
        },
        home: const Scaffold(body: Text('home')),
      ),
    );
    await service.initialize();
    await tester.pumpAndSettle();
  }

  void emit(Map<String, dynamic> data) {
    tapSource.emitOpened(data);
  }

  testWidgets(
    'when a chat notification is tapped then the order chat opens with the current profile',
    (tester) async {
      await pumpApp(tester);

      emit({
        'type': 'chat',
        'event': 'chat_message',
        'orderId': '512',
        'messageId': '77',
      });
      await tester.pumpAndSettle();

      expect(pushedRoutes, hasLength(1));
      final (routeName, arguments) = pushedRoutes.single;
      expect(routeName, AppRoute.chatScreen);
      expect(arguments, isA<ChatRouteArguments>());
      final chatArguments = arguments! as ChatRouteArguments;
      expect(chatArguments.orderId, 512);
      expect(chatArguments.currentUserProfileId, 903);
    },
  );

  testWidgets(
    'when the app is launched by a chat notification then the chat opens after initialize',
    (tester) async {
      tapSource.initialData = {
        'type': 'chat',
        'event': 'chat_message',
        'orderId': '88',
        'messageId': '9',
      };

      await pumpApp(tester);

      expect(pushedRoutes, hasLength(1));
      expect(pushedRoutes.single.$1, AppRoute.chatScreen);
      expect(
        (pushedRoutes.single.$2! as ChatRouteArguments).orderId,
        88,
      );
    },
  );

  testWidgets(
    'when a chat notification arrives logged out then it opens after login',
    (tester) async {
      authChanges.isAuthenticated = false;
      await pumpApp(tester);

      emit({
        'type': 'chat',
        'event': 'chat_message',
        'orderId': '640',
        'messageId': '3',
      });
      await tester.pumpAndSettle();

      expect(pushedRoutes.single.$1, AppRoute.loginScreen);
      expect(pushedRoutes, hasLength(1));

      authChanges.isAuthenticated = true;
      authChanges.notifyListeners();
      tester.binding.scheduleFrame();
      await tester.pumpAndSettle();

      expect(pushedRoutes, hasLength(2));
      expect(pushedRoutes.last.$1, AppRoute.chatScreen);
      final arguments = pushedRoutes.last.$2! as ChatRouteArguments;
      expect(arguments.orderId, 640);
      expect(arguments.currentUserProfileId, 903);
    },
  );

  testWidgets(
    'when a chat notification has an invalid payload then nothing is opened',
    (tester) async {
      await pumpApp(tester);

      final invalidPayloads = <Map<String, dynamic>>[
        {'type': 'chat', 'event': 'chat_message'},
        {'type': 'chat', 'event': 'chat_message', 'orderId': 'abc'},
        {'type': 'chat', 'event': 'chat_message', 'orderId': '-4'},
        {'type': 'chat', 'event': 'chat_message', 'orderId': '0'},
        {'type': 'chat', 'event': 'other_event', 'orderId': '12'},
        {'type': 'order', 'event': 'chat_message', 'orderId': '12'},
        {'event': 'chat_message', 'orderId': '12'},
      ];

      for (final payload in invalidPayloads) {
        emit(payload);
        await tester.pumpAndSettle();
      }

      expect(pushedRoutes, isEmpty);
    },
  );

  testWidgets(
    'when the profile cannot be loaded then the chat notification is ignored safely',
    (tester) async {
      profileStore.clear();
      sellerRepository.profileResult = const Left(
        ServerFailure('profile unavailable'),
      );
      await pumpApp(tester);

      emit({
        'type': 'chat',
        'event': 'chat_message',
        'orderId': '512',
        'messageId': '77',
      });
      await tester.pumpAndSettle();

      expect(pushedRoutes, isEmpty);
    },
  );

  testWidgets(
    'when an order notification is tapped then order navigation is unchanged',
    (tester) async {
      await pumpApp(tester);

      emit({
        'type': 'order',
        'event': 'order_accepted',
        'orderId': '321',
      });
      await tester.pumpAndSettle();

      expect(pushedRoutes, hasLength(2));
      expect(pushedRoutes[0].$1, AppRoute.mainScreen);
      final mainArguments = pushedRoutes[0].$2! as MainScreenRouteArguments;
      expect(mainArguments.initialPage, 2);

      expect(pushedRoutes[1].$1, AppRoute.orderDetailsScreen);
      final detailsArguments =
          pushedRoutes[1].$2! as OrderDetailsRouteArguments;
      expect(detailsArguments.orderId, 321);
      expect(detailsArguments.isSellerView, isFalse);
    },
  );
}

MeerUserProfile _profile({required int id}) {
  return MeerUserProfile(
    id: id,
    authUserId: UuidValue.fromString(
      '00000000-0000-4000-8000-000000000001',
    ),
    fullName: 'Test User',
    phone: '966501234567',
    role: 'customer',
    createdAt: DateTime.utc(2026),
  );
}

class _AuthChanges extends ChangeNotifier {
  bool isAuthenticated = true;
}

class _FakeNotificationTapSource implements NotificationTapSource {
  final StreamController<Map<String, dynamic>> _controller =
      StreamController<Map<String, dynamic>>.broadcast();

  Map<String, dynamic>? initialData;

  @override
  Stream<Map<String, dynamic>> get onNotificationOpened => _controller.stream;

  @override
  Future<Map<String, dynamic>?> getInitialNotificationData() async =>
      initialData;

  void emitOpened(Map<String, dynamic> data) {
    _controller.add(Map<String, dynamic>.from(data));
  }

  Future<void> dispose() => _controller.close();
}

class _FakeSellerRepository extends SellerRepository {
  Either<Failure, MeerUserProfile> profileResult = const Left(
    ServerFailure('No profile configured.'),
  );

  @override
  Future<Either<Failure, MeerUserProfile>> getMyProfile() async =>
      profileResult;
}
