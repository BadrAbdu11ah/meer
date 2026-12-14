import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/presentation/customer_orders/bloc/customer_orders_bloc.dart';
import 'package:meer_flutter/presentation/customer_orders/screen/customer_orders_screen.dart';
import 'package:meer_flutter/presentation/customer_orders/view/customer_orders_view.dart';
import 'package:meer_flutter/presentation/seller_orders/bloc/seller_orders_bloc.dart';
import 'package:meer_flutter/presentation/seller_orders/screen/seller_orders_screen.dart';
import 'package:meer_flutter/repository/order_repository.dart';

/// Pumps the tester until [predicate] returns true, up to [maxPumps] times.
/// Each pump advances time by [step]. Throws if the predicate is never met.
Future<void> _pumpUntil(
  WidgetTester tester,
  bool Function() predicate, {
  int maxPumps = 20,
  Duration step = Duration.zero,
}) async {
  for (var i = 0; i < maxPumps; i++) {
    await tester.pump(step);

    if (predicate()) {
      await tester.pump();
      return;
    }
  }

  throw TestFailure(
    '_pumpUntil: predicate not met after $maxPumps pumps',
  );
}

void main() {
  group('Order list pull-to-refresh and lifecycle widget tests', () {
    testWidgets(
      'customer order list supports pull-to-refresh with non-empty orders and waits for completion',
      (tester) async {
        final order1 = _presentation(
          id: 11,
          status: 'pending',
          isSellerView: false,
        );

        final order2 = _presentation(
          id: 11,
          status: 'preparing',
          isSellerView: false,
        );

        final refreshCompleter =
            Completer<Either<Failure, List<OrderPresentation>>>();

        final repo = _WidgetOrderRepository(
          customerQueue: [
            () async => Right([order1]),
            () => refreshCompleter.future,
          ],
        );

        final bloc = CustomerOrdersBloc(repo);

        await tester.pumpWidget(
          MaterialApp(
            home: BlocProvider.value(
              value: bloc,
              child: const CustomerOrdersScreen(),
            ),
          ),
        );

        bloc.add(const CustomerOrdersEvent.loadRequested());

        await _pumpUntil(
          tester,
          () => bloc.state is CustomerOrdersLoaded,
        );

        expect(find.byType(RefreshIndicator), findsOneWidget);
        expect(
          find.byKey(const ValueKey('customer-order-11')),
          findsOneWidget,
        );

        await tester.drag(
          find.byType(ListView),
          const Offset(0, 300),
        );

        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(repo.customerFetchCount, 2);
        expect(bloc.state, isA<CustomerOrdersLoaded>());

        expect(
          (bloc.state as CustomerOrdersLoaded).isRefreshing,
          isTrue,
        );

        expect(
          find.byType(RefreshProgressIndicator),
          findsOneWidget,
        );

        refreshCompleter.complete(Right([order2]));

        await _pumpUntil(
          tester,
          () =>
              bloc.state is CustomerOrdersLoaded &&
              !(bloc.state as CustomerOrdersLoaded).isRefreshing,
        );

        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();

        expect(
          (bloc.state as CustomerOrdersLoaded).isRefreshing,
          isFalse,
        );

        expect(
          (bloc.state as CustomerOrdersLoaded).orders,
          [order2],
        );

        await tester.pumpWidget(const SizedBox.shrink());

        await tester.runAsync(() async {
          await bloc.close();
          await repo.dispose();
        });
      },
    );

    testWidgets(
      'customer empty state supports pull-to-refresh inside a scrollable widget',
      (tester) async {
        final loadedOrder = _presentation(
          id: 22,
          status: 'pending',
          isSellerView: false,
        );

        final repo = _WidgetOrderRepository(
          customerQueue: [
            () async => const Right([]),
            () async => Right([loadedOrder]),
          ],
        );

        final bloc = CustomerOrdersBloc(repo);

        await tester.pumpWidget(
          MaterialApp(
            home: BlocProvider.value(
              value: bloc,
              child: const CustomerOrdersScreen(),
            ),
          ),
        );

        bloc.add(const CustomerOrdersEvent.loadRequested());

        await _pumpUntil(
          tester,
          () => bloc.state is CustomerOrdersLoaded,
        );

        expect(
          find.text(
            '\u0644\u0627 \u062a\u0648\u062c\u062f \u0637\u0644\u0628\u0627\u062a \u062d\u062a\u0649 \u0627\u0644\u0622\u0646.',
          ),
          findsOneWidget,
        );

        expect(find.byType(RefreshIndicator), findsOneWidget);

        final listView = tester.widget<ListView>(
          find.byType(ListView),
        );

        expect(
          listView.physics,
          isA<AlwaysScrollableScrollPhysics>(),
        );

        await tester.drag(
          find.byType(ListView),
          const Offset(0, 300),
        );

        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        await _pumpUntil(
          tester,
          () =>
              bloc.state is CustomerOrdersLoaded &&
              !(bloc.state as CustomerOrdersLoaded).isRefreshing,
        );

        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();

        expect(repo.customerFetchCount, 2);

        expect(
          find.byKey(const ValueKey('customer-order-22')),
          findsOneWidget,
        );

        await tester.pumpWidget(const SizedBox.shrink());

        await tester.runAsync(() async {
          await bloc.close();
          await repo.dispose();
        });
      },
    );

    testWidgets(
      'CustomerOrdersView onRefresh awaits completion of callback',
      (tester) async {
        final completer = Completer<void>();
        var finished = false;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CustomerOrdersView(
                orders: const [],
                onRefreshRequested: () async {
                  await completer.future;
                  finished = true;
                },
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        await tester.drag(
          find.byType(ListView),
          const Offset(0, 300),
        );

        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(finished, isFalse);

        expect(
          find.byType(RefreshProgressIndicator),
          findsOneWidget,
        );

        completer.complete();

        await tester.pump();
        await tester.pumpAndSettle();

        expect(finished, isTrue);
      },
    );

    testWidgets(
      'seller pull-to-refresh completes reliably when response is identical and refreshes on app resume',
      (tester) async {
        final order = _presentation(
          id: 33,
          status: 'pending',
          isSellerView: true,
        );

        final identicalRefreshCompleter =
            Completer<Either<Failure, List<OrderPresentation>>>();

        final repo = _WidgetOrderRepository(
          sellerQueue: [
            () async => Right([order]),
            () => identicalRefreshCompleter.future,
            () async => Right([order]),
          ],
        );

        final bloc = SellerOrdersBloc(repo);

        await tester.pumpWidget(
          MaterialApp(
            home: BlocProvider.value(
              value: bloc,
              child: const SellerOrdersScreen(),
            ),
          ),
        );

        bloc.add(const SellerOrdersEvent.loadRequested());

        await _pumpUntil(
          tester,
          () => bloc.state is SellerOrdersLoaded,
        );

        await tester.drag(
          find.byType(ListView),
          const Offset(0, 300),
        );

        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(repo.sellerFetchCount, 2);

        expect(
          (bloc.state as SellerOrdersLoaded).isRefreshing,
          isTrue,
        );

        identicalRefreshCompleter.complete(
          Right([
            _presentation(
              id: 33,
              status: 'pending',
              isSellerView: true,
            ),
          ]),
        );

        await _pumpUntil(
          tester,
          () =>
              bloc.state is SellerOrdersLoaded &&
              !(bloc.state as SellerOrdersLoaded).isRefreshing,
        );

        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();

        expect(
          (bloc.state as SellerOrdersLoaded).isRefreshing,
          isFalse,
        );

        expect(
          find.byType(RefreshProgressIndicator),
          findsNothing,
        );

        // App resume triggers RPC refresh and stream reconnect.
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.paused,
        );

        await tester.pump();

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );

        // Wait for the real asynchronous stream reconnection.
        await tester.runAsync(() async {
          final deadline = DateTime.now().add(
            const Duration(seconds: 5),
          );

          while (repo.watchCallCount < 2) {
            if (DateTime.now().isAfter(deadline)) {
              throw TestFailure(
                'Stream reconnection did not complete. '
                'Watch count: ${repo.watchCallCount}',
              );
            }

            await Future<void>.delayed(
              const Duration(milliseconds: 10),
            );
          }
        });

        // Process the BLoC event and RPC response in the widget test zone.
        await _pumpUntil(
          tester,
          () =>
              bloc.state is SellerOrdersLoaded &&
              !(bloc.state as SellerOrdersLoaded).isRefreshing &&
              repo.sellerFetchCount >= 3,
        );

        await tester.pump();

        expect(repo.sellerFetchCount, 3);
        expect(repo.watchCallCount, 2);

        await tester.pumpWidget(const SizedBox.shrink());

        await tester.runAsync(() async {
          await bloc.close();
          await repo.dispose();
        });
      },
    );
  });
}

class _WidgetOrderRepository extends OrderRepository {
  _WidgetOrderRepository({
    List<Future<Either<Failure, List<OrderPresentation>>> Function()>?
    customerQueue,
    List<Future<Either<Failure, List<OrderPresentation>>> Function()>?
    sellerQueue,
  }) : _customerQueue = customerQueue ?? [],
       _sellerQueue = sellerQueue ?? [];

  final List<Future<Either<Failure, List<OrderPresentation>>> Function()>
  _customerQueue;

  final List<Future<Either<Failure, List<OrderPresentation>>> Function()>
  _sellerQueue;

  final StreamController<OrderStreamEvent> _controller =
      StreamController<OrderStreamEvent>.broadcast();

  int customerFetchCount = 0;
  int sellerFetchCount = 0;
  int watchCallCount = 0;

  @override
  Future<Either<Failure, List<OrderPresentation>>> getMyCustomerOrders() {
    customerFetchCount++;

    if (_customerQueue.isEmpty) {
      return Future.value(const Right([]));
    }

    return _customerQueue.removeAt(0)();
  }

  @override
  Future<Either<Failure, List<OrderPresentation>>> getMySellerOrders() {
    sellerFetchCount++;

    if (_sellerQueue.isEmpty) {
      return Future.value(const Right([]));
    }

    return _sellerQueue.removeAt(0)();
  }

  @override
  Stream<OrderStreamEvent> watchMyOrderUpdates() {
    watchCallCount++;
    return _controller.stream;
  }

  Future<void> dispose() => _controller.close();
}

OrderPresentation _presentation({
  required int id,
  required String status,
  required bool isSellerView,
}) {
  return OrderPresentation(
    order: OrderInfo(
      id: id,
      customerId: 7,
      sellerId: 9,
      status: status,
      totalAmount: 50,
      createdAt: DateTime.utc(2026, 1, 1),
    ),
    counterpartyName: '\u0637\u0631\u0641 \u062a\u062c\u0631\u064a\u0628\u064a',
    isSellerView: isSellerView,
  );
}
