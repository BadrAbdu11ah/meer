import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/presentation/seller_orders/bloc/seller_orders_bloc.dart';
import 'package:meer_flutter/repository/order_repository.dart';

void main() {
  group('SellerOrdersBloc', () {
    late _FakeSellerOrderRepository repository;

    setUp(() {
      repository = _FakeSellerOrderRepository();
    });

    tearDown(() async {
      await repository.dispose();
    });

    test('refresh preserves existing orders and updatingOrderIds', () async {
      final order = _sellerOrder(id: 1, status: 'pending');
      final acceptCompleter = Completer<Either<Failure, bool>>();
      final refreshCompleter =
          Completer<Either<Failure, List<OrderPresentation>>>();

      repository.fetchQueue
        ..add(() async => Right([order]))
        ..add(() => refreshCompleter.future)
        ..add(() async => Right([_sellerOrder(id: 1, status: 'preparing')]));
      repository.acceptHandler = (_) => acceptCompleter.future;

      final bloc = SellerOrdersBloc(repository);
      bloc.add(const SellerOrdersEvent.loadRequested());
      await bloc.stream.firstWhere((s) => s is SellerOrdersLoaded);

      bloc.add(const SellerOrdersEvent.acceptRequested(orderId: 1));
      await Future<void>.delayed(Duration.zero);
      expect((bloc.state as SellerOrdersLoaded).updatingOrderIds, {1});

      final emittedDuringRefresh = <SellerOrdersState>[];
      final sub = bloc.stream.listen(emittedDuringRefresh.add);

      bloc.add(const SellerOrdersEvent.refreshRequested());
      await Future<void>.delayed(Duration.zero);

      expect(
        emittedDuringRefresh.any((s) => s is SellerOrdersLoading),
        isFalse,
      );
      expect(
        emittedDuringRefresh.single,
        SellerOrdersState.loaded(
          orders: [order],
          updatingOrderIds: const {1},
          isRefreshing: true,
        ),
      );

      refreshCompleter.complete(Right([order]));
      await Future<void>.delayed(Duration.zero);
      expect((bloc.state as SellerOrdersLoaded).isRefreshing, isFalse);
      expect((bloc.state as SellerOrdersLoaded).updatingOrderIds, {1});

      acceptCompleter.complete(const Right(true));
      await bloc.stream.firstWhere(
        (s) => s is SellerOrdersLoaded && s.updatingOrderIds.isEmpty,
      );

      await sub.cancel();
      await bloc.close();
    });

    test(
      'failed refresh preserves existing orders and exposes message',
      () async {
        final existing = _sellerOrder(id: 3, status: 'pending');
        repository.fetchQueue
          ..add(() async => Right([existing]))
          ..add(
            () async =>
                const Left(ServerFailure('تعذر تحميل الطلبات الواردة.')),
          );

        final bloc = SellerOrdersBloc(repository);
        bloc.add(const SellerOrdersEvent.loadRequested());
        await bloc.stream.firstWhere((s) => s is SellerOrdersLoaded);

        final finished = bloc.stream.firstWhere(
          (s) => s is SellerOrdersLoaded && !s.isRefreshing,
        );
        bloc.add(const SellerOrdersEvent.refreshRequested());
        final result = await finished as SellerOrdersLoaded;

        expect(result.orders, [existing]);
        expect(result.isRefreshing, isFalse);
        expect(result.message, 'تعذر تحميل الطلبات الواردة.');

        await bloc.close();
      },
    );

    test(
      'refresh completion is observable even when response is identical',
      () async {
        final order = _sellerOrder(id: 5, status: 'pending');
        final refreshCompleter =
            Completer<Either<Failure, List<OrderPresentation>>>();

        repository.fetchQueue
          ..add(() async => Right([order]))
          ..add(() => refreshCompleter.future);

        final bloc = SellerOrdersBloc(repository);
        bloc.add(const SellerOrdersEvent.loadRequested());
        await bloc.stream.firstWhere((s) => s is SellerOrdersLoaded);

        final states = <SellerOrdersState>[];
        final sub = bloc.stream.listen(states.add);

        bloc.add(const SellerOrdersEvent.refreshRequested());
        await Future<void>.delayed(Duration.zero);

        refreshCompleter.complete(Right([order]));
        await Future<void>.delayed(Duration.zero);

        expect(states, [
          SellerOrdersState.loaded(orders: [order], isRefreshing: true),
          SellerOrdersState.loaded(orders: [order], isRefreshing: false),
        ]);

        await sub.cancel();
        await bloc.close();
      },
    );

    test(
      'prevents unnecessary concurrent refresh calls and stale overwrites',
      () async {
        final initial = _sellerOrder(id: 1, status: 'pending');
        final updated = _sellerOrder(id: 1, status: 'preparing');
        final firstRefresh =
            Completer<Either<Failure, List<OrderPresentation>>>();

        repository.fetchQueue
          ..add(() async => Right([initial]))
          ..add(() => firstRefresh.future);

        final bloc = SellerOrdersBloc(repository);
        bloc.add(const SellerOrdersEvent.loadRequested());
        await bloc.stream.firstWhere((s) => s is SellerOrdersLoaded);

        bloc.add(const SellerOrdersEvent.refreshRequested());
        bloc.add(const SellerOrdersEvent.refreshRequested());
        await Future<void>.delayed(Duration.zero);

        // Only 1 refresh RPC was executed alongside initial load (total = 2).
        expect(repository.fetchCallCount, 2);

        firstRefresh.complete(Right([updated]));
        await Future<void>.delayed(Duration.zero);
        expect((bloc.state as SellerOrdersLoaded).orders, [updated]);

        await bloc.close();
      },
    );

    test(
      'stream updates trigger an RPC refresh and coalesce bursts',
      () async {
        final initial = _sellerOrder(id: 1, status: 'pending');
        final updated = _sellerOrder(id: 1, status: 'cancelled');
        final inFlightRefresh =
            Completer<Either<Failure, List<OrderPresentation>>>();
        final followUp = _sellerOrder(id: 1, status: 'completed');

        repository.fetchQueue
          ..add(() async => Right([initial]))
          ..add(() => inFlightRefresh.future)
          ..add(() async => Right([followUp]));

        final bloc = SellerOrdersBloc(repository);
        bloc.add(const SellerOrdersEvent.loadRequested());
        await bloc.stream.firstWhere((s) => s is SellerOrdersLoaded);

        // Emit burst of stream events synchronously -> coalesced into 1 RPC.
        repository
          ..emitOrderEvent(orderId: 1, status: 'cancelled')
          ..emitOrderEvent(orderId: 1, status: 'cancelled')
          ..emitOrderEvent(orderId: 1, status: 'cancelled');
        await Future<void>.delayed(Duration.zero);

        expect(repository.fetchCallCount, 2);

        // Additional events arriving while RPC #2 is in flight coalesce into at most 1 follow-up.
        repository
          ..emitOrderEvent(orderId: 1, status: 'completed')
          ..emitOrderEvent(orderId: 1, status: 'completed');
        await Future<void>.delayed(Duration.zero);
        expect(repository.fetchCallCount, 2);

        inFlightRefresh.complete(Right([updated]));
        await bloc.stream.firstWhere(
          (s) =>
              s is SellerOrdersLoaded &&
              !s.isRefreshing &&
              s.orders.first == followUp,
        );

        expect(repository.fetchCallCount, 3);
        await bloc.close();
      },
    );

    test(
      'subscriptions are cancelled on close and no duplicate subscriptions are created',
      () async {
        repository.fetchQueue.add(() async => const Right([]));

        final bloc = SellerOrdersBloc(repository);
        bloc.add(const SellerOrdersEvent.loadRequested());
        await bloc.stream.firstWhere((s) => s is SellerOrdersLoaded);

        bloc.add(const SellerOrdersEvent.refreshRequested());
        bloc.add(const SellerOrdersEvent.refreshRequested());
        await Future<void>.delayed(Duration.zero);

        expect(repository.watchCallCount, 1);
        expect(repository.activeStreamListeners, 1);

        await bloc.close();
        expect(repository.activeStreamListeners, 0);
      },
    );

    test('resumed event reconnects stream and refreshes from RPC', () async {
      final order1 = _sellerOrder(id: 1, status: 'pending');
      final order2 = _sellerOrder(id: 2, status: 'pending');

      repository.fetchQueue
        ..add(() async => Right([order1]))
        ..add(() async => Right([order1, order2]));

      final bloc = SellerOrdersBloc(repository);
      bloc.add(const SellerOrdersEvent.loadRequested());
      await bloc.stream.firstWhere((s) => s is SellerOrdersLoaded);

      bloc.add(const SellerOrdersEvent.resumed());
      await bloc.stream.firstWhere(
        (s) =>
            s is SellerOrdersLoaded && !s.isRefreshing && s.orders.length == 2,
      );

      expect(repository.watchCallCount, 2);
      expect(repository.fetchCallCount, 2);

      await bloc.close();
    });
  });
}

class _FakeSellerOrderRepository extends OrderRepository {
  final List<Future<Either<Failure, List<OrderPresentation>>> Function()>
  fetchQueue = [];
  Future<Either<Failure, bool>> Function(int orderId)? acceptHandler;

  StreamController<OrderStreamEvent>? _streamController;

  int fetchCallCount = 0;
  int watchCallCount = 0;
  int activeStreamListeners = 0;

  void emitOrderEvent({required int orderId, required String status}) {
    _streamController?.add(
      OrderStreamEvent(
        type: 'status_changed',
        orderId: orderId,
        status: status,
        updatedAt: DateTime.utc(2026, 6, 1),
      ),
    );
  }

  @override
  Future<Either<Failure, List<OrderPresentation>>> getMySellerOrders() {
    fetchCallCount++;
    if (fetchQueue.isEmpty) {
      return Future.value(const Right([]));
    }
    return fetchQueue.removeAt(0)();
  }

  @override
  Future<Either<Failure, bool>> acceptMyOrder(int orderId) {
    if (acceptHandler != null) {
      return acceptHandler!(orderId);
    }
    return Future.value(const Right(true));
  }

  @override
  Stream<OrderStreamEvent> watchMyOrderUpdates() {
    watchCallCount++;
    _streamController ??= StreamController<OrderStreamEvent>.broadcast(
      onListen: () => activeStreamListeners++,
      onCancel: () => activeStreamListeners--,
    );
    return _streamController!.stream;
  }

  Future<void> dispose() async => _streamController?.close();
}

OrderPresentation _sellerOrder({required int id, required String status}) {
  return OrderPresentation(
    order: OrderInfo(
      id: id,
      customerId: 7,
      sellerId: 9,
      status: status,
      totalAmount: 50,
      createdAt: DateTime.utc(2026, 1, 1),
    ),
    counterpartyName: 'عميل الاختبار',
    isSellerView: true,
  );
}
