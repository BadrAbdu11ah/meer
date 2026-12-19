import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/app_router.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/constant/app_route.dart';
import 'package:meer_flutter/core/id/injection.dart';
import 'package:meer_flutter/core/routes/chat_route_arguments.dart';
import 'package:meer_flutter/core/routes/order_details_route_arguments.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';
import 'package:meer_flutter/presentation/chat/bloc/chat_bloc.dart';
import 'package:meer_flutter/presentation/chat/screen/chat_screen.dart';
import 'package:meer_flutter/presentation/conversation/bloc/conversations_bloc.dart';
import 'package:meer_flutter/presentation/conversation/screen/conversations_screen.dart';
import 'package:meer_flutter/presentation/customer_orders/bloc/customer_orders_bloc.dart';
import 'package:meer_flutter/presentation/customer_orders/screen/customer_orders_screen.dart';
import 'package:meer_flutter/presentation/order_details/bloc/order_details_bloc.dart';
import 'package:meer_flutter/presentation/order_details/screen/order_details_screen.dart';
import 'package:meer_flutter/presentation/seller_orders/bloc/seller_orders_bloc.dart';
import 'package:meer_flutter/presentation/seller_orders/screen/seller_orders_screen.dart';
import 'package:meer_flutter/repository/chat_repository.dart';
import 'package:meer_flutter/repository/order_repository.dart';
import 'package:meer_flutter/repository/seller_repository.dart';

import '../support/chat_test_fakes.dart';

void main() {
  late FakeChatApi chatApi;
  late _FakeOrderRepository orderRepository;
  late _AuthChanges authChanges;
  late CurrentUserProfileStore profileStore;

  setUp(() async {
    await sl.reset();

    chatApi = FakeChatApi();
    chatApi.getMyConversationsHandler = (_, _) async => [
      _conversation(orderId: 601),
      _conversation(orderId: 602, conversationStatus: 'closed'),
    ];
    chatApi.getMyConversationHandler = (orderId) async => OrderConversation(
      id: orderId,
      orderId: orderId,
      status: orderId == 602 || orderId == 701 ? 'closed' : 'open',
      createdAt: DateTime.utc(2026),
    );
    chatApi.getMessagesHandler = (_, _, _, _) async => const [];

    orderRepository = _FakeOrderRepository();
    authChanges = _AuthChanges();
    profileStore = CurrentUserProfileStore(
      _FakeSellerRepository(),
      authChanges,
      () => authChanges.isAuthenticated,
    )..setProfile(_profile(id: 903));

    sl.registerSingleton<CurrentUserProfileStore>(profileStore);
    sl.registerFactory<ConversationsBloc>(
      () => ConversationsBloc(ChatRepository(api: chatApi)),
    );
    sl.registerFactory<ChatBloc>(
      () => ChatBloc(ChatRepository(api: chatApi)),
    );
    sl.registerFactory<OrderDetailsBloc>(
      () => OrderDetailsBloc(orderRepository),
    );
    sl.registerFactory<SellerOrdersBloc>(
      () => SellerOrdersBloc(orderRepository),
    );
  });

  tearDown(() async {
    await sl.reset();
    await orderRepository.dispose();
    profileStore.dispose();
    authChanges.dispose();
  });

  testWidgets('customer orders opens the inbox and back returns to orders', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        BlocProvider(
          create: (_) =>
              CustomerOrdersBloc(orderRepository)
                ..add(const CustomerOrdersEvent.loadRequested()),
          child: const CustomerOrdersScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('customer-orders-conversations')),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const ValueKey('customer-orders-conversations')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ConversationsScreen), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(CustomerOrdersScreen), findsOneWidget);
    expect(find.byType(ConversationsScreen), findsNothing);
  });

  testWidgets('seller orders opens the inbox and back returns to orders', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        BlocProvider(
          create: (_) =>
              SellerOrdersBloc(orderRepository)
                ..add(const SellerOrdersEvent.loadRequested()),
          child: const SellerOrdersScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('seller-orders-conversations')),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const ValueKey('seller-orders-conversations')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ConversationsScreen), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(SellerOrdersScreen), findsOneWidget);
    expect(find.byType(ConversationsScreen), findsNothing);
  });

  testWidgets('inbox opens each selected order with the current profile ID', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_routeLauncher(AppRoute.conversationsScreen)));
    await tester.tap(find.byKey(const ValueKey('open-route')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('conversation-tile-601')));
    await tester.pumpAndSettle();
    _expectChatArguments(tester, orderId: 601, profileId: 903);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('conversation-tile-602')));
    await tester.pumpAndSettle();
    _expectChatArguments(tester, orderId: 602, profileId: 903);
    expect(chatApi.conversationIdsRequested, [601, 602]);
  });

  for (final isSellerView in [false, true]) {
    testWidgets(
      '${isSellerView ? 'seller' : 'customer'} order details opens chat '
      'with its order and profile IDs, including a closed conversation',
      (tester) async {
        const orderId = 701;
        orderRepository.orderDetails = _orderPresentation(
          orderId: orderId,
          isSellerView: isSellerView,
          status: 'cancelled',
        );

        await tester.pumpWidget(
          _app(
            _routeLauncher(
              AppRoute.orderDetailsScreen,
              arguments: OrderDetailsRouteArguments(
                orderId: orderId,
                isSellerView: isSellerView,
              ),
            ),
          ),
        );
        await tester.tap(find.byKey(const ValueKey('open-route')));
        await tester.pumpAndSettle();

        expect(find.byType(OrderDetailsScreen), findsOneWidget);
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('order-details-chat')),
          300,
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('order-details-chat')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const ValueKey('order-details-chat')));
        await tester.pumpAndSettle();

        _expectChatArguments(tester, orderId: orderId, profileId: 903);
        expect(
          find.byKey(const ValueKey('chat-closed-banner')),
          findsOneWidget,
        );
        final chatArguments = AppRouter.onGenerateRoute(
          const RouteSettings(
            name: AppRoute.chatScreen,
            arguments: ChatRouteArguments(
              orderId: orderId,
              currentUserProfileId: 903,
            ),
          ),
        );
        expect(chatArguments, isNotNull);
      },
    );
  }
}

Widget _app(Widget home) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    onGenerateRoute: AppRouter.onGenerateRoute,
    home: home,
  );
}

Widget _routeLauncher(
  String routeName, {
  Object? arguments,
}) {
  return Scaffold(
    body: Builder(
      builder: (context) => Center(
        child: TextButton(
          key: const ValueKey('open-route'),
          onPressed: () {
            Navigator.of(context).pushNamed(
              routeName,
              arguments: arguments,
            );
          },
          child: const Text('Open'),
        ),
      ),
    ),
  );
}

void _expectChatArguments(
  WidgetTester tester, {
  required int orderId,
  required int profileId,
}) {
  final screen = tester.widget<ChatScreen>(find.byType(ChatScreen));
  expect(screen.orderId, orderId);
  expect(screen.currentUserProfileId, profileId);
}

ConversationPresentation _conversation({
  required int orderId,
  String conversationStatus = 'open',
}) {
  final conversation = makeConversationPresentation(
    orderId: orderId,
    status: conversationStatus,
  );
  return conversation;
}

OrderPresentation _orderPresentation({
  required int orderId,
  required bool isSellerView,
  required String status,
}) {
  final order = makeConversationPresentation(orderId: orderId).order.copyWith(
    status: status,
  );
  return OrderPresentation(
    order: order,
    counterpartyName: 'مشارك تجريبي',
    isSellerView: isSellerView,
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

class _FakeSellerRepository extends SellerRepository {}

class _FakeOrderRepository extends OrderRepository {
  OrderPresentation? orderDetails;
  final StreamController<OrderStreamEvent> _orderUpdates =
      StreamController<OrderStreamEvent>.broadcast();

  @override
  Stream<OrderStreamEvent> watchMyOrderUpdates() => _orderUpdates.stream;

  Future<void> dispose() => _orderUpdates.close();

  @override
  Future<Either<Failure, List<OrderPresentation>>> getMyCustomerOrders() async {
    return const Right([]);
  }

  @override
  Future<Either<Failure, List<OrderPresentation>>> getMySellerOrders() async {
    return const Right([]);
  }

  @override
  Future<Either<Failure, OrderPresentation>> getMyOrderDetails(
    int orderId, {
    required bool isSellerView,
  }) async {
    final presentation = orderDetails;
    if (presentation == null || presentation.order.id != orderId) {
      return const Left(ServerFailure('No order configured.'));
    }
    return Right(presentation);
  }
}
