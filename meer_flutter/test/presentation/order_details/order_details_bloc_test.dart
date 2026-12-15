import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/presentation/order_details/bloc/order_details_bloc.dart';
import 'package:meer_flutter/repository/order_repository.dart';

void main() {
  group('OrderDetailsBloc realtime updates', () {
    late _FakeOrderRepository repository;
    late OrderDetailsBloc bloc;

    setUp(() {
      repository = _FakeOrderRepository(
        initialPresentation: _presentation(status: 'pending'),
      );
      bloc = OrderDetailsBloc(repository);
    });

    tearDown(() async {
      if (!bloc.isClosed) await bloc.close();
      await repository.close();
    });

    test('starts the stream subscription when details are loaded', () async {
      await _loadDetails(bloc);

      expect(repository.watchCalls, 1);
      expect(repository.detailsCalls, 1);
    });

    test('matching order event reloads the current details', () async {
      await _loadDetails(bloc);
      repository.currentPresentation = _presentation(status: 'preparing');

      final updated = bloc.stream.firstWhere(
        (state) => state.maybeWhen(
          loaded: (presentation, _, _) =>
              presentation.order.status == 'preparing',
          orElse: () => false,
        ),
      );
      repository.emitEvent(orderId: 41, status: 'preparing');

      final state = await updated;

      expect(repository.detailsCalls, 2);
      expect(_statusOf(state), 'preparing');
    });

    test('ignores events for another order', () async {
      await _loadDetails(bloc);

      repository.emitEvent(orderId: 99, status: 'preparing');
      await _settle();

      expect(repository.detailsCalls, 1);
      expect(_statusOf(bloc.state), 'pending');
    });

    test(
      'coalesces a burst of events for the same order into one RPC',
      () async {
        await _loadDetails(bloc);
        repository.currentPresentation = _presentation(status: 'ready');

        final updated = bloc.stream.firstWhere(
          (state) => _statusOf(state) == 'ready',
        );
        repository
          ..emitEvent(orderId: 41, status: 'preparing')
          ..emitEvent(orderId: 41, status: 'ready');

        await updated;
        await _settle();

        expect(repository.detailsCalls, 2);
        expect(_statusOf(bloc.state), 'ready');
      },
    );

    test(
      'event during a fetch causes only one necessary follow-up RPC',
      () async {
        await _loadDetails(bloc);

        final firstRefresh = Completer<Either<Failure, OrderPresentation>>();
        repository.nextDetailsResponse = () => firstRefresh.future;

        repository.currentPresentation = _presentation(status: 'preparing');
        repository.emitEvent(orderId: 41, status: 'preparing');
        await _waitUntil(() => repository.detailsCalls == 2);
        expect(repository.maxConcurrentDetailsCalls, 1);

        repository.currentPresentation = _presentation(status: 'ready');
        repository.emitEvent(orderId: 41, status: 'ready');

        firstRefresh.complete(
          Right(_presentation(status: 'preparing')),
        );

        final finalState = bloc.stream.firstWhere(
          (state) => _statusOf(state) == 'ready',
        );
        await finalState;
        await _settle();

        expect(repository.detailsCalls, 3);
        expect(repository.maxConcurrentDetailsCalls, 1);
        expect(_statusOf(bloc.state), 'ready');
      },
    );

    test(
      'failed stream refresh preserves the last loaded presentation',
      () async {
        await _loadDetails(bloc);
        final original = _loadedPresentation(bloc.state);
        repository.nextDetailsResponse = () async =>
            Left(ServerFailure('تعذر تحديث التفاصيل.'));

        final failedRefresh = bloc.stream.firstWhere(
          (state) => state.maybeWhen(
            loaded: (_, _, message) => message != null,
            orElse: () => false,
          ),
        );
        repository.emitEvent(orderId: 41, status: 'preparing');

        final failedState = await failedRefresh;

        expect(_loadedPresentation(failedState), same(original));
        expect(_statusOf(failedState), 'pending');
      },
    );

    test('manual refresh continues to work', () async {
      await _loadDetails(bloc);
      repository.currentPresentation = _presentation(status: 'preparing');

      final updated = bloc.stream.firstWhere(
        (state) => _statusOf(state) == 'preparing',
      );
      bloc.add(const OrderDetailsEvent.refreshRequested());

      await updated;
      expect(repository.detailsCalls, 2);
      expect(_statusOf(bloc.state), 'preparing');
    });

    test(
      'local action event is absorbed by its post-action details fetch',
      () async {
        repository.currentPresentation = _presentation(
          status: 'pending',
          isSellerView: true,
        );

        await _loadDetails(bloc, isSellerView: true);

        repository.onAccept = (orderId) async {
          repository.currentPresentation = _presentation(
            status: 'preparing',
            isSellerView: true,
          );

          repository.emitEvent(
            orderId: orderId,
            status: 'preparing',
          );

          return const Right(true);
        };

        final actionCompleted = bloc.stream.firstWhere(
          (state) =>
              _statusOf(state) == 'preparing' &&
              state.maybeWhen(
                loaded: (_, isUpdating, message) =>
                    !isUpdating && message != null,
                orElse: () => false,
              ),
        );

        bloc.add(const OrderDetailsEvent.acceptRequested());

        await actionCompleted;
        await _settle();

        expect(repository.detailsCalls, 2);
        expect(repository.maxConcurrentDetailsCalls, 1);
        expect(_statusOf(bloc.state), 'preparing');
      },
    );

    test('closing the bloc cancels its stream subscription', () async {
      await _loadDetails(bloc);
      expect(repository.detailsCalls, 1);

      await bloc.close();
      repository.emitEvent(orderId: 41, status: 'preparing');
      await _settle();

      expect(repository.detailsCalls, 1);
    });

    test(
      'manual refresh during post-action fetch is not lost',
      () async {
        repository.currentPresentation = _presentation(
          status: 'pending',
          isSellerView: true,
        );

        await _loadDetails(bloc, isSellerView: true);

        final postActionFetch = Completer<Either<Failure, OrderPresentation>>();

        repository.nextDetailsResponse = () => postActionFetch.future;

        repository.onAccept = (orderId) async {
          repository.currentPresentation = _presentation(
            status: 'ready',
            isSellerView: true,
          );
          return const Right(true);
        };

        bloc.add(const OrderDetailsEvent.acceptRequested());

        // انتظر بدء جلب التفاصيل بعد نجاح القبول.
        await _waitUntil(() => repository.detailsCalls == 2);

        // أرسل تحديثًا يدويًا أثناء انتظار استجابة الجلب.
        bloc.add(const OrderDetailsEvent.refreshRequested());
        await _settle();

        expect(repository.detailsCalls, 2);

        final finalState = bloc.stream.firstWhere(
          (state) => _statusOf(state) == 'ready',
        );

        // انتهى جلب ما بعد الإجراء، ويجب تنفيذ التحديث اليدوي المعلق.
        postActionFetch.complete(
          Right(
            _presentation(
              status: 'preparing',
              isSellerView: true,
            ),
          ),
        );

        await finalState;
        await _settle();

        expect(repository.detailsCalls, 3);
        expect(repository.maxConcurrentDetailsCalls, 1);
        expect(_statusOf(bloc.state), 'ready');
      },
    );

    test(
      'ignores stale details response when viewing context changes',
      () async {
        await _loadDetails(bloc);

        final oldResponse = Completer<Either<Failure, OrderPresentation>>();

        repository.nextDetailsResponse = () => oldResponse.future;

        repository.currentPresentation = _presentation(
          status: 'preparing',
          isSellerView: true,
        );

        final emittedStates = <OrderDetailsState>[];
        final subscription = bloc.stream.listen(emittedStates.add);

        // ابدأ جلبًا جديدًا في سياق المشتري.
        bloc.add(const OrderDetailsEvent.refreshRequested());

        await _waitUntil(() => repository.detailsCalls == 2);

        // غيّر منظور العرض أثناء انتظار الاستجابة.
        bloc.add(
          const OrderDetailsEvent.loadRequested(
            orderId: 41,
            isSellerView: true,
          ),
        );

        await _settle();

        // أعد استجابة قديمة تخص منظور المشتري.
        oldResponse.complete(
          Right(
            _presentation(
              status: 'stale-response',
              isSellerView: false,
            ),
          ),
        );

        final sellerState = await bloc.stream.firstWhere(
          (state) => state.maybeWhen(
            loaded: (presentation, _, _) =>
                presentation.isSellerView &&
                presentation.order.status == 'preparing',
            orElse: () => false,
          ),
        );

        await _settle();

        expect(repository.detailsCalls, 3);
        expect(repository.maxConcurrentDetailsCalls, 1);
        expect(repository.requestedSellerViews, [false, false, true]);

        expect(
          emittedStates.any(
            (state) => _statusOf(state) == 'stale-response',
          ),
          isFalse,
        );

        expect(_loadedPresentation(sellerState).isSellerView, isTrue);
        expect(_statusOf(bloc.state), 'preparing');

        await subscription.cancel();
      },
    );

    test(
      'ignores action result after switching to another order',
      () async {
        repository.currentPresentation = _presentation(
          status: 'pending',
          isSellerView: true,
          orderId: 41,
        );

        await _loadDetails(bloc, isSellerView: true);

        final acceptCompleter = Completer<Either<Failure, bool>>();

        var acceptStarted = false;

        repository.onAccept = (orderId) {
          acceptStarted = true;
          return acceptCompleter.future;
        };

        final emittedStates = <OrderDetailsState>[];
        final subscription = bloc.stream.listen(emittedStates.add);

        // ابدأ قبول الطلب 41 واترك العملية معلقة.
        bloc.add(const OrderDetailsEvent.acceptRequested());

        await _waitUntil(() => acceptStarted);

        // انتقل إلى الطلب 42 أثناء تنفيذ عملية القبول.
        repository.currentPresentation = _presentation(
          status: 'pending',
          isSellerView: true,
          orderId: 42,
        );

        bloc.add(
          const OrderDetailsEvent.loadRequested(
            orderId: 42,
            isSellerView: true,
          ),
        );

        await _settle();

        // يجب ألا يبدأ جلب جديد قبل انتهاء الإجراء القديم.
        expect(repository.detailsCalls, 1);

        final order42Loaded = bloc.stream.firstWhere(
          (state) => state.maybeWhen(
            loaded: (presentation, _, _) => presentation.order.id == 42,
            orElse: () => false,
          ),
        );

        // أكمل عملية قبول الطلب القديم.
        acceptCompleter.complete(const Right(true));

        await order42Loaded;
        await _settle();

        expect(repository.requestedOrderIds, [41, 42]);
        expect(repository.detailsCalls, 2);
        expect(repository.maxConcurrentDetailsCalls, 1);

        expect(
          _loadedPresentation(bloc.state).order.id,
          42,
        );

        expect(
          emittedStates.any(
            (state) => state.maybeWhen(
              loaded: (_, _, message) => message == 'تم قبول الطلب.',
              orElse: () => false,
            ),
          ),
          isFalse,
        );

        await subscription.cancel();
      },
    );

    test(
      'old order stream event does not trigger an extra refresh after switching orders',
      () async {
        repository.currentPresentation = _presentation(
          status: 'pending',
          isSellerView: true,
          orderId: 41,
        );

        await _loadDetails(bloc, isSellerView: true);

        final acceptCompleter = Completer<Either<Failure, bool>>();
        var acceptStarted = false;

        repository.onAccept = (orderId) {
          acceptStarted = true;
          return acceptCompleter.future;
        };

        // ابدأ قبول الطلب 41 واتركه معلقًا.
        bloc.add(const OrderDetailsEvent.acceptRequested());
        await _waitUntil(() => acceptStarted);

        // وصول حدث Stream للطلب 41 أثناء الإجراء.
        repository.emitEvent(
          orderId: 41,
          status: 'preparing',
        );

        await _settle();

        // لا يُسمح بجلب إضافي أثناء تنفيذ الإجراء.
        expect(repository.detailsCalls, 1);

        // انتقل إلى الطلب 42.
        repository.currentPresentation = _presentation(
          status: 'pending',
          isSellerView: true,
          orderId: 42,
        );

        final order42Loaded = bloc.stream.firstWhere(
          (state) => state.maybeWhen(
            loaded: (presentation, _, _) => presentation.order.id == 42,
            orElse: () => false,
          ),
        );

        bloc.add(
          const OrderDetailsEvent.loadRequested(
            orderId: 42,
            isSellerView: true,
          ),
        );

        await _settle();

        // لم يبدأ الجلب بعد، لأن الإجراء القديم ما زال معلقًا.
        expect(repository.detailsCalls, 1);

        // أكمل إجراء الطلب القديم.
        acceptCompleter.complete(const Right(true));

        await order42Loaded;
        await _settle();

        // جلب الطلب الجديد مرة واحدة فقط.
        expect(repository.requestedOrderIds, [41, 42]);
        expect(repository.detailsCalls, 2);
        expect(repository.maxConcurrentDetailsCalls, 1);

        expect(_statusOf(bloc.state), 'pending');
        expect(_loadedPresentation(bloc.state).order.id, 42);
      },
    );

    test(
      'ignores stale fetch response after switching away and back to the same order',
      () async {
        await _loadDetails(bloc);

        final staleResponse = Completer<Either<Failure, OrderPresentation>>();

        repository.nextDetailsResponse = () => staleResponse.future;

        repository.currentPresentation = _presentation(
          status: 'ready',
          orderId: 41,
        );

        final emittedStates = <OrderDetailsState>[];
        final subscription = bloc.stream.listen(emittedStates.add);

        // ابدأ جلبًا جديدًا للطلب 41، واترك الاستجابة معلقة.
        bloc.add(const OrderDetailsEvent.refreshRequested());
        await _waitUntil(() => repository.detailsCalls == 2);

        // انتقل إلى الطلب 42.
        bloc.add(
          const OrderDetailsEvent.loadRequested(
            orderId: 42,
            isSellerView: true,
          ),
        );
        await _settle();

        // ارجع إلى الطلب 41 وبنفس منظور العرض الأصلي.
        bloc.add(
          const OrderDetailsEvent.loadRequested(
            orderId: 41,
            isSellerView: false,
          ),
        );
        await _settle();

        final currentState = bloc.stream.firstWhere(
          (state) => _statusOf(state) == 'ready',
        );

        // أعد الاستجابة القديمة.
        staleResponse.complete(
          Right(_presentation(status: 'stale-response')),
        );

        await currentState;
        await _settle();

        expect(repository.detailsCalls, 3);
        expect(repository.maxConcurrentDetailsCalls, 1);

        expect(
          emittedStates.any(
            (state) => _statusOf(state) == 'stale-response',
          ),
          isFalse,
        );

        expect(_loadedPresentation(bloc.state).order.id, 41);
        expect(_statusOf(bloc.state), 'ready');

        await subscription.cancel();
      },
    );

    test(
      'ignores stale action result after switching away and back to the same order',
      () async {
        repository.currentPresentation = _presentation(
          status: 'pending',
          isSellerView: true,
          orderId: 41,
        );

        await _loadDetails(bloc, isSellerView: true);

        final acceptCompleter = Completer<Either<Failure, bool>>();
        var acceptStarted = false;

        repository.onAccept = (orderId) {
          acceptStarted = true;
          return acceptCompleter.future;
        };

        final emittedStates = <OrderDetailsState>[];
        final subscription = bloc.stream.listen(emittedStates.add);

        // ابدأ قبول الطلب 41 واترك العملية معلقة.
        bloc.add(const OrderDetailsEvent.acceptRequested());
        await _waitUntil(() => acceptStarted);

        // انتقل إلى الطلب 42.
        bloc.add(
          const OrderDetailsEvent.loadRequested(
            orderId: 42,
            isSellerView: true,
          ),
        );
        await _settle();

        // ارجع إلى الطلب 41.
        bloc.add(
          const OrderDetailsEvent.loadRequested(
            orderId: 41,
            isSellerView: true,
          ),
        );
        await _settle();

        expect(repository.detailsCalls, 1);

        // أكمل عملية القبول القديمة.
        acceptCompleter.complete(const Right(true));

        final currentOrderLoaded = bloc.stream.firstWhere(
          (state) => state.maybeWhen(
            loaded: (presentation, isUpdating, message) =>
                presentation.order.id == 41 && !isUpdating && message == null,
            orElse: () => false,
          ),
        );

        await currentOrderLoaded;
        await _settle();

        // يجب أن يحدث جلب واحد فقط للسياق الحالي.
        expect(repository.detailsCalls, 2);
        expect(repository.requestedOrderIds, [41, 41]);
        expect(repository.maxConcurrentDetailsCalls, 1);

        expect(_loadedPresentation(bloc.state).order.id, 41);
        expect(_statusOf(bloc.state), 'pending');

        // لا تظهر نتيجة الإجراء القديم رغم العودة إلى الطلب نفسه.
        expect(
          emittedStates.any(
            (state) => state.maybeWhen(
              loaded: (_, _, message) => message == 'تم قبول الطلب.',
              orElse: () => false,
            ),
          ),
          isFalse,
        );

        await subscription.cancel();
      },
    );
  });
}

Future<void> _loadDetails(
  OrderDetailsBloc bloc, {
  bool isSellerView = false,
}) async {
  final loaded = bloc.stream.firstWhere(
    (state) => state is OrderDetailsLoaded,
  );
  bloc.add(
    OrderDetailsEvent.loadRequested(
      orderId: 41,
      isSellerView: isSellerView,
    ),
  );
  await loaded;
}

String? _statusOf(OrderDetailsState state) {
  return state.maybeWhen(
    loaded: (presentation, _, _) => presentation.order.status,
    orElse: () => null,
  );
}

OrderPresentation _loadedPresentation(OrderDetailsState state) {
  return state.maybeWhen(
    loaded: (presentation, _, _) => presentation,
    orElse: () => throw StateError('Expected a loaded order details state.'),
  );
}

OrderPresentation _presentation({
  required String status,
  bool isSellerView = false,
  int orderId = 41,
}) {
  return OrderPresentation(
    order: OrderInfo(
      id: orderId,
      customerId: 7,
      sellerId: 9,
      status: status,
      totalAmount: 25,
      createdAt: DateTime.utc(2026, 1, 1),
    ),
    counterpartyName: 'أسرة تجريبية',
    isSellerView: isSellerView,
  );
}

class _FakeOrderRepository extends OrderRepository {
  _FakeOrderRepository({required OrderPresentation initialPresentation})
    : currentPresentation = initialPresentation,
      super();

  final requestedSellerViews = <bool>[];
  final requestedOrderIds = <int>[];
  final StreamController<OrderStreamEvent> _updates =
      StreamController<OrderStreamEvent>.broadcast(sync: true);

  OrderPresentation currentPresentation;
  int watchCalls = 0;
  int detailsCalls = 0;
  int activeDetailsCalls = 0;
  int maxConcurrentDetailsCalls = 0;

  Future<Either<Failure, OrderPresentation>> Function()? nextDetailsResponse;
  Future<Either<Failure, bool>> Function(int orderId)? onAccept;

  @override
  Stream<OrderStreamEvent> watchMyOrderUpdates() {
    watchCalls++;
    return _updates.stream;
  }

  @override
  Future<Either<Failure, OrderPresentation>> getMyOrderDetails(
    int orderId, {
    required bool isSellerView,
  }) async {
    requestedSellerViews.add(isSellerView);
    requestedOrderIds.add(orderId);
    detailsCalls++;
    activeDetailsCalls++;
    if (activeDetailsCalls > maxConcurrentDetailsCalls) {
      maxConcurrentDetailsCalls = activeDetailsCalls;
    }

    try {
      final response = nextDetailsResponse;
      nextDetailsResponse = null;
      if (response != null) return await response();
      return Right(currentPresentation);
    } finally {
      activeDetailsCalls--;
    }
  }

  @override
  Future<Either<Failure, bool>> acceptMyOrder(int orderId) async {
    final action = onAccept;
    if (action != null) return action(orderId);
    return const Right(true);
  }

  void emitEvent({required int orderId, required String status}) {
    _updates.add(
      OrderStreamEvent(
        type: 'status_changed',
        orderId: orderId,
        status: status,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  Future<void> close() => _updates.close();
}

Future<void> _settle() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

Future<void> _waitUntil(
  bool Function() predicate, {
  Duration timeout = const Duration(seconds: 2),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (!predicate()) {
    if (DateTime.now().isAfter(deadline)) {
      throw TestFailure(
        'Condition was not met within ${timeout.inMilliseconds}ms.',
      );
    }
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}
