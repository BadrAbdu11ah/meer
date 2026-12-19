import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/constant/app_route.dart';
import 'package:meer_flutter/core/routes/order_details_route_arguments.dart';
import 'package:meer_flutter/presentation/customer_orders/view/customer_orders_view.dart';
import 'package:meer_flutter/presentation/main/bloc/main_bloc.dart';
import 'package:meer_flutter/presentation/customer_orders/view/widgets/customer_order_card.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';
import 'package:meer_flutter/core/services/location_service.dart';
import 'package:meer_flutter/presentation/customer_orders/view/widgets/order_status_tracker.dart';
import 'package:meer_flutter/presentation/home/bloc/home_bloc.dart';
import 'package:meer_flutter/presentation/main/logic/select_main_tab.dart';
import 'package:meer_flutter/presentation/order_details/view/order_details_view.dart';
import 'package:meer_flutter/presentation/seller_orders/view/seller_orders_view.dart';
import 'package:meer_flutter/presentation/seller_orders/view/widgets/seller_order_card.dart';
import 'package:meer_flutter/repository/local/city_local_repository.dart';
import 'package:meer_flutter/repository/product_repository.dart';
import 'package:meer_flutter/repository/seller_repository.dart';

OrderPresentation _presentation({
  int id = 5,
  String status = 'pending',
  bool isSellerView = false,
  String fulfillmentMethod = 'delivery',
  String counterpartyName = 'أسرة النور',
  int itemCount = 2,
}) {
  return OrderPresentation(
    order: OrderInfo(
      id: id,
      customerId: 7,
      sellerId: 9,
      status: status,
      fulfillmentMethod: fulfillmentMethod,
      totalAmount: 120,
      createdAt: DateTime.utc(2026, 1, 1, 10, 30),
      items: List.generate(
        itemCount,
        (index) => OrderItem(
          orderId: id,
          productId: index + 1,
          quantity: 1,
          price: 50,
        ),
      ),
    ),
    counterpartyName: counterpartyName,
    isSellerView: isSellerView,
  );
}

Widget _wrap(Widget child, {Map<String, WidgetBuilder>? routes}) {
  return MaterialApp(
    home: Scaffold(body: child),
    routes: routes ?? const {},
  );
}

void _useTallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 1.0;

  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  group('Order list cards', () {
    testWidgets('customer card shows tracking-oriented content', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          CustomerOrderCard(
            presentation: _presentation(status: 'preparing'),
            onTap: () {},
          ),
        ),
      );

      expect(find.text('طلب رقم #5'), findsOneWidget);
      expect(find.text('قيد التجهيز'), findsOneWidget);
      expect(find.text('الأسرة تحضّر طلبك الآن'), findsOneWidget);
      expect(find.text('أسرة النور'), findsOneWidget);
      expect(find.text('الأسرة'), findsOneWidget);
      expect(find.text('2 منتجات'), findsOneWidget);
      expect(find.text('توصيل'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    });

    testWidgets('seller card shows operational content and pending banner', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          SellerOrderCard(
            presentation: _presentation(
              status: 'pending',
              isSellerView: true,
              counterpartyName: 'أحمد محمد',
            ),
            onTap: () {},
          ),
        ),
      );

      expect(find.text('أحمد محمد'), findsOneWidget);
      expect(find.text('طلب جديد'), findsOneWidget);
      expect(find.text('يتطلب قرارك: قبول الطلب أو رفضه'), findsOneWidget);
      expect(find.textContaining('طلب رقم #5'), findsOneWidget);
      expect(find.text('توصيل للعميل'), findsOneWidget);
      expect(find.text('2 منتجات'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('customer and seller cards render different layouts', (
      tester,
    ) async {
      final order = _presentation();

      await tester.pumpWidget(
        _wrap(
          ListView(
            children: [
              CustomerOrderCard(
                presentation: order,
                onTap: () {},
              ),
              SellerOrderCard(
                presentation: order.copyWith(isSellerView: true),
                onTap: () {},
              ),
            ],
          ),
        ),
      );

      // Customer-facing wording only appears on the customer card.
      expect(find.text('بانتظار قبول الأسرة'), findsOneWidget);
      expect(find.text('بانتظار قبول الأسرة للطلب'), findsOneWidget);

      // Seller-facing wording only appears on the seller card.
      expect(find.text('طلب جديد'), findsOneWidget);
      expect(find.text('يتطلب قرارك: قبول الطلب أو رفضه'), findsOneWidget);
    });

    testWidgets('tapping a card invokes onTap', (tester) async {
      var tapped = false;

      await tester.pumpWidget(
        _wrap(
          CustomerOrderCard(
            presentation: _presentation(),
            onTap: () => tapped = true,
          ),
        ),
      );

      await tester.tap(find.byType(CustomerOrderCard));
      await tester.pump();

      expect(tapped, isTrue);
    });
  });

  group('Order details — customer', () {
    testWidgets('pending order shows tracker, family, chat and cancel', (
      tester,
    ) async {
      _useTallSurface(tester);

      await tester.pumpWidget(
        _wrap(
          OrderDetailsView(
            presentation: _presentation(status: 'pending'),
            isUpdating: false,
            onCancel: () {},
            onAccept: () {},
            onReject: () {},
            onMarkReady: () {},
            onMarkCompleted: () {},
            onOpenChat: () {},
          ),
        ),
      );

      expect(find.text('تقدم طلبك'), findsOneWidget);
      expect(find.byType(OrderStatusTracker), findsOneWidget);
      expect(find.text('الأسرة'), findsWidgets);
      expect(find.text('المنتجات (2)'), findsOneWidget);
      expect(find.text('ملخص المبلغ'), findsOneWidget);
      expect(find.byKey(const ValueKey('order-details-chat')), findsOneWidget);
      expect(find.text('إلغاء الطلب'), findsOneWidget);

      // Seller actions must not appear for the customer.
      expect(find.text('قبول الطلب'), findsNothing);
      expect(find.text('رفض الطلب'), findsNothing);
      expect(find.text('الإجراء التالي'), findsNothing);
    });

    testWidgets('completed order hides cancel and keeps tracker', (
      tester,
    ) async {
      _useTallSurface(tester);

      await tester.pumpWidget(
        _wrap(
          OrderDetailsView(
            presentation: _presentation(status: 'completed'),
            isUpdating: false,
            onCancel: () {},
            onAccept: () {},
            onReject: () {},
            onMarkReady: () {},
            onMarkCompleted: () {},
            onOpenChat: () {},
          ),
        ),
      );

      expect(find.byType(OrderStatusTracker), findsOneWidget);
      expect(find.text('إلغاء الطلب'), findsNothing);
      expect(find.text('قبول الطلب'), findsNothing);
    });

    testWidgets('cancelled order shows cancelled state without actions', (
      tester,
    ) async {
      _useTallSurface(tester);

      await tester.pumpWidget(
        _wrap(
          OrderDetailsView(
            presentation: _presentation(status: 'cancelled'),
            isUpdating: false,
            onCancel: () {},
            onAccept: () {},
            onReject: () {},
            onMarkReady: () {},
            onMarkCompleted: () {},
            onOpenChat: () {},
          ),
        ),
      );

      expect(find.text('تم إلغاء هذا الطلب'), findsWidgets);
      expect(find.text('إلغاء الطلب'), findsNothing);
      expect(find.text('قبول الطلب'), findsNothing);
    });
  });

  group('Order details — seller', () {
    testWidgets('pending order shows accept/reject actions and no tracker', (
      tester,
    ) async {
      _useTallSurface(tester);

      await tester.pumpWidget(
        _wrap(
          OrderDetailsView(
            presentation: _presentation(
              status: 'pending',
              isSellerView: true,
              counterpartyName: 'أحمد محمد',
            ),
            isUpdating: false,
            onCancel: () {},
            onAccept: () {},
            onReject: () {},
            onMarkReady: () {},
            onMarkCompleted: () {},
            onOpenChat: () {},
          ),
        ),
      );

      expect(find.text('العميل'), findsOneWidget);
      expect(find.text('أحمد محمد'), findsOneWidget);
      expect(find.text('الإجراء التالي'), findsOneWidget);
      expect(find.text('قبول الطلب'), findsOneWidget);
      expect(find.text('رفض الطلب'), findsOneWidget);
      expect(find.byKey(const ValueKey('order-details-chat')), findsOneWidget);

      // The customer tracker must not appear for the seller.
      expect(find.byType(OrderStatusTracker), findsNothing);
      expect(find.text('إلغاء الطلب'), findsNothing);
    });

    testWidgets('preparing order shows mark-ready action only', (
      tester,
    ) async {
      _useTallSurface(tester);

      await tester.pumpWidget(
        _wrap(
          OrderDetailsView(
            presentation: _presentation(
              status: 'preparing',
              isSellerView: true,
            ),
            isUpdating: false,
            onCancel: () {},
            onAccept: () {},
            onReject: () {},
            onMarkReady: () {},
            onMarkCompleted: () {},
            onOpenChat: () {},
          ),
        ),
      );

      expect(find.text('الطلب جاهز للتسليم'), findsOneWidget);
      expect(find.text('قبول الطلب'), findsNothing);
      expect(find.text('رفض الطلب'), findsNothing);
      expect(find.text('تأكيد تسليم الطلب'), findsNothing);
    });

    testWidgets('ready order shows confirm-completion action only', (
      tester,
    ) async {
      _useTallSurface(tester);

      await tester.pumpWidget(
        _wrap(
          OrderDetailsView(
            presentation: _presentation(
              status: 'ready',
              isSellerView: true,
            ),
            isUpdating: false,
            onCancel: () {},
            onAccept: () {},
            onReject: () {},
            onMarkReady: () {},
            onMarkCompleted: () {},
            onOpenChat: () {},
          ),
        ),
      );

      expect(find.text('تأكيد تسليم الطلب'), findsOneWidget);
      expect(find.text('قبول الطلب'), findsNothing);
      expect(find.text('الطلب جاهز للتسليم'), findsNothing);
    });

    testWidgets('completed and cancelled orders expose no actions', (
      tester,
    ) async {
      _useTallSurface(tester);

      for (final status in ['completed', 'cancelled']) {
        await tester.pumpWidget(
          _wrap(
            OrderDetailsView(
              presentation: _presentation(
                status: status,
                isSellerView: true,
              ),
              isUpdating: false,
              onCancel: () {},
              onAccept: () {},
              onReject: () {},
              onMarkReady: () {},
              onMarkCompleted: () {},
              onOpenChat: () {},
            ),
          ),
        );

        expect(find.text('قبول الطلب'), findsNothing);
        expect(find.text('رفض الطلب'), findsNothing);
        expect(find.text('الطلب جاهز للتسليم'), findsNothing);
        expect(find.text('تأكيد تسليم الطلب'), findsNothing);
        expect(
          find.textContaining('لا توجد إجراءات مطلوبة'),
          findsWidgets,
        );
      }
    });
  });

  group('Empty states and navigation', () {
    testWidgets('customer empty state encourages exploring products', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(const CustomerOrdersView(orders: [])),
      );

      expect(find.text('لا توجد طلبات حتى الآن.'), findsOneWidget);
      expect(find.text('استكشف المنتجات'), findsOneWidget);
    });

    testWidgets(
      'explore products button invokes the provided callback '
      'without pushing a route',
      (tester) async {
        var exploreCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CustomerOrdersView(
                orders: const [],
                onExploreProducts: () => exploreCount++,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('استكشف المنتجات'));
        await tester.pumpAndSettle();

        expect(exploreCount, 1);
        // No route was pushed: the orders view is still the only page.
        expect(find.byType(CustomerOrdersView), findsOneWidget);
      },
    );

    testWidgets(
      'explore callback requests a home refresh and selects the home tab',
      (tester) async {
        final mainBloc = MainBloc();
        final authChanges = _TestAuthChanges();
        final profileStore = CurrentUserProfileStore(
          SellerRepository(),
          authChanges,
          () => false,
        );
        final homeBloc = HomeBloc(
          ProductRepository(),
          CityLocalRepository(),
          LocationService(),
          SellerRepository(),
          profileStore,
        );

        addTearDown(() async {
          await mainBloc.close();
          await homeBloc.close();
          profileStore.dispose();
          authChanges.dispose();
        });

        // Simulate the user currently being on the orders tab (index 2).
        mainBloc.add(const MainEvent.pageChanged(2));
        await tester.pump();
        await tester.pump();
        expect(mainBloc.state.currentPage, 2);
        expect(homeBloc.state, const HomeState.initial());

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: BlocProvider<MainBloc>.value(
                value: mainBloc,
                child: Builder(
                  builder: (context) => FilledButton(
                    onPressed: () => selectMainTab(
                      context,
                      page: 0,
                      homeBloc: homeBloc,
                    ),
                    child: const Text('go home'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('go home'));
        await tester.pump();
        await tester.pump();

        // Same two operations as the bottom navigation home tap:
        // refresh home products and switch MainBloc to page 0.
        expect(mainBloc.state.currentPage, 0);
        expect(mainBloc.state.visitedPages, contains(0));
        expect(
          homeBloc.state,
          isNot(const HomeState.initial()),
        );
      },
    );

    testWidgets(
      'selecting the already-active home tab does not refresh products',
      (tester) async {
        final mainBloc = MainBloc();
        final authChanges = _TestAuthChanges();
        final profileStore = CurrentUserProfileStore(
          SellerRepository(),
          authChanges,
          () => false,
        );
        final homeBloc = HomeBloc(
          ProductRepository(),
          CityLocalRepository(),
          LocationService(),
          SellerRepository(),
          profileStore,
        );

        addTearDown(() async {
          await mainBloc.close();
          await homeBloc.close();
          profileStore.dispose();
          authChanges.dispose();
        });

        // MainBloc starts on page 0 already.
        expect(mainBloc.state.currentPage, 0);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: BlocProvider<MainBloc>.value(
                value: mainBloc,
                child: Builder(
                  builder: (context) => FilledButton(
                    onPressed: () => selectMainTab(
                      context,
                      page: 0,
                      homeBloc: homeBloc,
                    ),
                    child: const Text('go home'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('go home'));
        await tester.pump();
        await tester.pump();

        expect(mainBloc.state.currentPage, 0);
        expect(homeBloc.state, const HomeState.initial());
      },
    );

    testWidgets('seller empty state renders', (tester) async {
      await tester.pumpWidget(
        _wrap(const SellerOrdersView(orders: [])),
      );

      expect(find.text('لا توجد طلبات واردة حاليًا.'), findsOneWidget);
    });

    testWidgets('tapping a customer order card opens customer details', (
      tester,
    ) async {
      OrderDetailsRouteArguments? captured;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomerOrdersView(
              orders: [_presentation(id: 9)],
            ),
          ),
          onGenerateRoute: (settings) {
            if (settings.name == AppRoute.orderDetailsScreen) {
              captured = settings.arguments as OrderDetailsRouteArguments;

              return MaterialPageRoute<void>(
                builder: (_) => const Scaffold(body: Text('details')),
              );
            }

            return null;
          },
        ),
      );

      await tester.tap(find.byKey(const ValueKey('customer-order-9')));
      await tester.pumpAndSettle();

      expect(captured?.orderId, 9);
      expect(captured?.isSellerView, isFalse);
      expect(find.text('details'), findsOneWidget);
    });

    testWidgets('tapping a seller order card opens seller details', (
      tester,
    ) async {
      OrderDetailsRouteArguments? captured;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SellerOrdersView(
              orders: [_presentation(id: 10, isSellerView: true)],
            ),
          ),
          onGenerateRoute: (settings) {
            if (settings.name == AppRoute.orderDetailsScreen) {
              captured = settings.arguments as OrderDetailsRouteArguments;

              return MaterialPageRoute<void>(
                builder: (_) => const Scaffold(body: Text('details')),
              );
            }

            return null;
          },
        ),
      );

      await tester.tap(find.byKey(const ValueKey('seller-order-10')));
      await tester.pumpAndSettle();

      expect(captured?.orderId, 10);
      expect(captured?.isSellerView, isTrue);
      expect(find.text('details'), findsOneWidget);
    });
  });
}

class _TestAuthChanges extends ChangeNotifier {
  bool isAuthenticated = false;
}
