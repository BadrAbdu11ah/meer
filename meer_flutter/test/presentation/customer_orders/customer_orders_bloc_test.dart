import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/presentation/customer_orders/bloc/customer_orders_bloc.dart';
import 'package:meer_flutter/repository/order_repository.dart';

void main() {
  group('CustomerOrdersBloc', () {
    late _FakeCustomerOrderRepository repository;

    setUp(() {
      repository = _FakeCustomerOrderRepository();
    });

    tearDown(() async {
      await repository.dispose();
    });

    test('initial load still emits loading before loaded', () async {
      final order = _order(id: 1, status: 'pending');
      final completer = Completer<Either<Failure, List<OrderPresentation>>>();
      repository.fetchQueue.add(() => completer.future);

      final bloc = CustomerOrdersBloc(repository);
      final emitted = <CustomerOrdersState>[];
      final sub = bloc.stream.listen(emitted.add);

      bloc.add(const CustomerOrdersEvent.loadRequested());
      await Future<void>.delayed(Duration.zero);

      expect(emitted, [const CustomerOrdersState.loading()]);

      completer.complete(Right([order]));
      await Future<void>.delayed(Duration.zero);

      expect(emitted, [
        const CustomerOrdersState.loading(),
        CustomerOrdersState.loaded(orders: [order], isRefreshing: false),
      ]);

      await sub.cancel();
      await bloc.close();
    });

    test(
      'refresh preserves existing orders and replaces them on success',
      () async {
        final initialOrder = _order(id: 1, status: 'pending');
        final updatedOrder = _order(id: 1, status: 'preparing');
        final refreshCompleter =
            Completer<Either<Failure, List<OrderPresentation>>>();

        repository.fetchQueue
          ..add(() async => Right([initialOrder]))
          ..add(() => refreshCompleter.future);

        final bloc = CustomerOrdersBloc(repository);
        bloc.add(const CustomerOrdersEvent.loadRequested());
        await bloc.stream.firstWhere((s) => s is CustomerOrdersLoaded);

        final states = <CustomerOrdersState>[];
        final sub = bloc.stream.listen(states.add);

        bloc.add(const CustomerOrdersEvent.refreshRequested());
        await Future<void>.delayed(Duration.zero);

        expect(states, hasLength(1));
        expect(
          states.single,
          CustomerOrdersState.loaded(
            orders: [initialOrder],
            isRefreshing: true,
          ),
        );
        expect(states.any((s) => s is CustomerOrdersLoading), isFalse);

        refreshCompleter.complete(Right([updatedOrder]));
        await Future<void>.delayed(Duration.zero);

        expect(
          states.last,
          CustomerOrdersState.loaded(
            orders: [updatedOrder],
            isRefreshing: false,
          ),
        );

        await sub.cancel();
        await bloc.close();
      },
    );

    test(
      'failed refresh preserves existing orders and exposes failure message',
      () async {
        final existingOrder = _order(id: 2, status: 'pending');
        repository.fetchQueue
          ..add(() async => Right([existingOrder]))
          ..add(
            () async => const Left(OfflineFailure('تعذر الاتصال بالخادم.')),
          );

        final bloc = CustomerOrdersBloc(repository);
        bloc.add(const CustomerOrdersEvent.loadRequested());
        await bloc.stream.firstWhere((s) => s is CustomerOrdersLoaded);

        final finished = bloc.stream.firstWhere(
          (s) => s is CustomerOrdersLoaded && !s.isRefreshing,
        );
        bloc.add(const CustomerOrdersEvent.refreshRequested());
        final resultState = await finished as CustomerOrdersLoaded;

        expect(resultState.orders, [existingOrder]);
        expect(resultState.isRefreshing, isFalse);
        expect(resultState.message, 'تعذر الاتصال بالخادم.');

        await bloc.close();
      },
    );

    test(
      'cancellingOrderIds are preserved during background refresh',
      () async {
        final order = _order(id: 10, status: 'pending');
        final cancelCompleter = Completer<Either<Failure, bool>>();
        final refreshCompleter =
            Completer<Either<Failure, List<OrderPresentation>>>();

        repository.fetchQueue
          ..add(() async => Right([order]))
          ..add(() => refreshCompleter.future)
          ..add(() async => Right([_order(id: 10, status: 'cancelled')]));
        repository.cancelHandler = (_) => cancelCompleter.future;

        final bloc = CustomerOrdersBloc(repository);
        bloc.add(const CustomerOrdersEvent.loadRequested());
        await bloc.stream.firstWhere((s) => s is CustomerOrdersLoaded);

        bloc.add(const CustomerOrdersEvent.cancelRequested(orderId: 10));
        await Future<void>.delayed(Duration.zero);

        expect(
          (bloc.state as CustomerOrdersLoaded).cancellingOrderIds,
          {10},
        );

        bloc.add(const CustomerOrdersEvent.refreshRequested());
        await Future<void>.delayed(Duration.zero);
        expect((bloc.state as CustomerOrdersLoaded).isRefreshing, isTrue);
        expect((bloc.state as CustomerOrdersLoaded).cancellingOrderIds, {10});

        refreshCompleter.complete(Right([order]));
        await Future<void>.delayed(Duration.zero);
        expect((bloc.state as CustomerOrdersLoaded).isRefreshing, isFalse);
        expect((bloc.state as CustomerOrdersLoaded).cancellingOrderIds, {10});

        cancelCompleter.complete(const Right(true));
        await bloc.stream.firstWhere(
          (s) => s is CustomerOrdersLoaded && s.cancellingOrderIds.isEmpty,
        );

        await bloc.close();
      },
    );

    test(
      'repeated refresh events do not start unnecessary concurrent requests',
      () async {
        final initialOrder = _order(id: 1, status: 'pending');
        final updatedOrder = _order(id: 1, status: 'ready');

        final refreshCompleter =
            Completer<Either<Failure, List<OrderPresentation>>>();

        repository.fetchQueue
          ..add(() async => Right([initialOrder]))
          ..add(() => refreshCompleter.future);

        final bloc = CustomerOrdersBloc(repository);

        bloc.add(const CustomerOrdersEvent.loadRequested());

        await bloc.stream.firstWhere(
          (state) => state is CustomerOrdersLoaded,
        );

        bloc.add(const CustomerOrdersEvent.refreshRequested());

        await Future<void>.delayed(Duration.zero);

        bloc.add(const CustomerOrdersEvent.refreshRequested());

        await Future<void>.delayed(Duration.zero);

        // Initial load + one refresh only.
        expect(repository.fetchCallCount, 2);

        expect(
          (bloc.state as CustomerOrdersLoaded).isRefreshing,
          isTrue,
        );

        refreshCompleter.complete(Right([updatedOrder]));

        await bloc.stream.firstWhere(
          (state) =>
              state is CustomerOrdersLoaded &&
              !state.isRefreshing &&
              state.orders.length == 1 &&
              identical(state.orders.single, updatedOrder),
        );

        expect(repository.fetchCallCount, 2);

        await bloc.close();
      },
    );

    test(
      'activating the screen during an in-flight refresh defers one follow-up request',
      () async {
        final initialOrder = _order(id: 1, status: 'pending');
        final refreshedOrder = _order(id: 1, status: 'ready');
        final latestOrder = _order(id: 1, status: 'completed');

        final refreshCompleter =
            Completer<Either<Failure, List<OrderPresentation>>>();

        final followUpRefreshCompleter =
            Completer<Either<Failure, List<OrderPresentation>>>();

        repository.fetchQueue
          ..add(() async => Right([initialOrder]))
          ..add(() => refreshCompleter.future)
          ..add(() => followUpRefreshCompleter.future);

        final bloc = CustomerOrdersBloc(repository);

        // Initial load.
        bloc.add(const CustomerOrdersEvent.loadRequested());

        await bloc.stream.firstWhere(
          (state) => state is CustomerOrdersLoaded,
        );

        // Start a refresh and keep its RPC pending.
        bloc.add(const CustomerOrdersEvent.refreshRequested());

        await bloc.stream.firstWhere(
          (state) => state is CustomerOrdersLoaded && state.isRefreshing,
        );

        expect(repository.fetchCallCount, 2);

        // Leave the screen while the refresh is still running.
        bloc.add(const CustomerOrdersEvent.deactivated());

        await Future<void>.delayed(Duration.zero);

        // Return to the screen before the previous request finishes.
        bloc.add(const CustomerOrdersEvent.activated());

        await Future<void>.delayed(Duration.zero);

        final fetchCallsWhileRefreshing = repository.fetchCallCount;

        // Listen for the final result before completing either request.
        final finalLoadedState = bloc.stream.firstWhere(
          (state) =>
              state is CustomerOrdersLoaded &&
              !state.isRefreshing &&
              state.orders.length == 1 &&
              identical(state.orders.single, latestOrder),
        );

        // Finish the original request.
        refreshCompleter.complete(Right([refreshedOrder]));

        // Complete the deferred refresh request.
        followUpRefreshCompleter.complete(Right([latestOrder]));

        await finalLoadedState;

        await bloc.close();

        // Activation must not start a concurrent RPC.
        expect(fetchCallsWhileRefreshing, 2);

        // One follow-up RPC should run after the original request finishes.
        expect(repository.fetchCallCount, 3);
      },
    );

    test(
      'deactivated cancels stream and activated reconnects and refreshes',
      () async {
        final order1 = _order(id: 1, status: 'pending');
        final order2 = _order(id: 1, status: 'preparing');
        final order3 = _order(id: 1, status: 'ready');

        repository.fetchQueue
          ..add(() async => Right([order1]))
          ..add(() async => Right([order2]))
          ..add(() async => Right([order3]));

        final bloc = CustomerOrdersBloc(repository);
        bloc.add(const CustomerOrdersEvent.loadRequested());
        await bloc.stream.firstWhere((s) => s is CustomerOrdersLoaded);

        expect(repository.watchCallCount, 1);
        expect(repository.activeStreamListeners, 1);

        bloc.add(const CustomerOrdersEvent.deactivated());
        await Future<void>.delayed(Duration.zero);
        expect(repository.activeStreamListeners, 0);

        // Stream events while deactivated should not trigger RPCs.
        repository.emitOrderEvent(orderId: 1, status: 'preparing');
        await Future<void>.delayed(Duration.zero);
        expect(repository.fetchCallCount, 1);

        bloc.add(const CustomerOrdersEvent.activated());
        await bloc.stream.firstWhere(
          (s) => s is CustomerOrdersLoaded && s.orders.first == order2,
        );
        expect(repository.watchCallCount, 2);
        expect(repository.activeStreamListeners, 1);

        // Active stream event triggers RPC refresh.
        repository.emitOrderEvent(orderId: 1, status: 'ready');
        await bloc.stream.firstWhere(
          (s) => s is CustomerOrdersLoaded && s.orders.first == order3,
        );
        expect(repository.fetchCallCount, 3);

        await bloc.close();
        expect(repository.activeStreamListeners, 0);
      },
    );

    test(
      'resumed refreshes and reconnects only when active',
      () async {
        final order1 = _order(id: 1, status: 'pending');
        final order2 = _order(id: 1, status: 'completed');

        repository.fetchQueue
          ..add(() async => Right([order1]))
          ..add(() async => Right([order2]));

        final bloc = CustomerOrdersBloc(repository);
        bloc.add(const CustomerOrdersEvent.loadRequested());
        await bloc.stream.firstWhere((s) => s is CustomerOrdersLoaded);

        bloc.add(const CustomerOrdersEvent.deactivated());
        await Future<void>.delayed(Duration.zero);

        // Resumed while inactive must not refresh or reconnect.
        bloc.add(const CustomerOrdersEvent.resumed());
        await Future<void>.delayed(Duration.zero);
        expect(repository.fetchCallCount, 1);
        expect(repository.watchCallCount, 1);

        bloc.add(const CustomerOrdersEvent.activated());
        await bloc.stream.firstWhere(
          (s) => s is CustomerOrdersLoaded && s.orders.first == order2,
        );
        expect(repository.fetchCallCount, 2);
        expect(repository.watchCallCount, 2);

        await bloc.close();
      },
    );

    test(
      'stream reconnects with bounded retry backoff after errors',
      () async {
        final order = _order(id: 1, status: 'pending');
        repository.fetchQueue.add(() async => Right([order]));
        repository.usePerCallStreamControllers = true;

        final retryDelays = <Duration>[];
        final bloc = CustomerOrdersBloc(
          repository,
          streamRetryDelayBuilder: (attempt) {
            final delay = Duration(milliseconds: 5 * (1 << attempt));
            retryDelays.add(delay);
            return delay;
          },
        );

        bloc.add(const CustomerOrdersEvent.loadRequested());
        await bloc.stream.firstWhere((s) => s is CustomerOrdersLoaded);
        expect(repository.watchCallCount, 1);

        // Trigger consecutive stream failures up to max retries (5).
        for (var i = 0; i < 6; i++) {
          final currentController = repository.streamControllers.last;
          currentController.addError(StateError('socket dropped'));
          await Future<void>.delayed(const Duration(milliseconds: 200));
        }

        // Initial connect (1) + max 5 retries = 6 total subscriptions.
        expect(retryDelays, hasLength(5));
        expect(repository.watchCallCount, 6);

        await bloc.close();
      },
    );
  });
}

class _FakeCustomerOrderRepository extends OrderRepository {
  final List<Future<Either<Failure, List<OrderPresentation>>> Function()>
  fetchQueue = [];
  Future<Either<Failure, bool>> Function(int orderId)? cancelHandler;

  final List<StreamController<OrderStreamEvent>> streamControllers = [];
  StreamController<OrderStreamEvent>? _sharedController;
  bool usePerCallStreamControllers = false;

  int fetchCallCount = 0;
  int watchCallCount = 0;
  int activeStreamListeners = 0;

  void emitOrderEvent({required int orderId, required String status}) {
    final controller = usePerCallStreamControllers
        ? streamControllers.last
        : _sharedController;
    controller?.add(
      OrderStreamEvent(
        type: 'status_changed',
        orderId: orderId,
        status: status,
        updatedAt: DateTime.utc(2026, 6, 1),
      ),
    );
  }

  @override
  Future<Either<Failure, List<OrderPresentation>>> getMyCustomerOrders() {
    fetchCallCount++;
    if (fetchQueue.isEmpty) {
      return Future.value(const Right([]));
    }
    return fetchQueue.removeAt(0)();
  }

  @override
  Future<Either<Failure, bool>> cancelMyOrder(int orderId) {
    if (cancelHandler != null) {
      return cancelHandler!(orderId);
    }
    return Future.value(const Right(true));
  }

  @override
  Stream<OrderStreamEvent> watchMyOrderUpdates() {
    watchCallCount++;
    if (usePerCallStreamControllers) {
      late final StreamController<OrderStreamEvent> controller;
      controller = StreamController<OrderStreamEvent>(
        onListen: () => activeStreamListeners++,
        onCancel: () => activeStreamListeners--,
      );
      streamControllers.add(controller);
      return controller.stream;
    }

    _sharedController ??= StreamController<OrderStreamEvent>.broadcast(
      onListen: () => activeStreamListeners++,
      onCancel: () => activeStreamListeners--,
    );
    return _sharedController!.stream;
  }

  Future<void> dispose() async {
    await _sharedController?.close();
    for (final controller in streamControllers) {
      await controller.close();
    }
  }
}

OrderPresentation _order({required int id, required String status}) {
  return OrderPresentation(
    order: OrderInfo(
      id: id,
      customerId: 7,
      sellerId: 9,
      status: status,
      totalAmount: 50,
      createdAt: DateTime.utc(2026, 1, 1),
    ),
    counterpartyName: 'أسرة الاختبار',
    isSellerView: false,
  );
}
