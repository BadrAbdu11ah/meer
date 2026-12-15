import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/presentation/shared/orders/order_updates_subscription.dart';

void main() {
  group('OrderUpdatesSubscription', () {
    test('start creates only one active subscription', () async {
      final controller = StreamController<OrderStreamEvent>.broadcast(
        sync: true,
      );

      var watchCalls = 0;

      final subscription = OrderUpdatesSubscription(
        watchOrders: () {
          watchCalls++;
          return controller.stream;
        },
        onOrderUpdate: (_) {},
      );

      subscription.start();
      subscription.start();

      expect(watchCalls, 1);
      expect(subscription.isActive, isTrue);
      expect(subscription.hasSubscription, isTrue);

      await subscription.dispose();
      await controller.close();
    });

    test('coalesces multiple events into one update callback', () async {
      final controller = StreamController<OrderStreamEvent>.broadcast(
        sync: true,
      );

      var updateCalls = 0;

      final subscription = OrderUpdatesSubscription(
        watchOrders: () => controller.stream,
        onOrderUpdate: (_) => updateCalls++,
      );

      subscription.start();

      controller
        ..add(_orderEvent())
        ..add(_orderEvent())
        ..add(_orderEvent());

      expect(updateCalls, 0);

      await Future<void>.delayed(Duration.zero);

      expect(updateCalls, 1);

      await subscription.dispose();
      await controller.close();
    });

    test(
      'burst with multiple distinct orderIds delivers all IDs in one callback',
      () async {
        final controller = StreamController<OrderStreamEvent>.broadcast(
          sync: true,
        );

        final receivedEvents = <Map<int, OrderStreamEvent>>[];

        final subscription = OrderUpdatesSubscription(
          watchOrders: () => controller.stream,
          onOrderUpdate: (events) {
            receivedEvents.add(Map<int, OrderStreamEvent>.from(events));
          },
        );

        subscription.start();

        // Three events: orders 1, 2, and 1 again.
        controller
          ..add(_orderEventForId(1))
          ..add(_orderEventForId(2))
          ..add(_orderEventForId(1));

        await Future<void>.delayed(Duration.zero);

        // Must fire exactly once with both distinct IDs.
        expect(receivedEvents, hasLength(1));
        expect(receivedEvents.single.keys, {1, 2});

        await subscription.dispose();
        await controller.close();
      },
    );

    test(
      'callback receives the event associated with its orderId',
      () async {
        final controller = StreamController<OrderStreamEvent>.broadcast(
          sync: true,
        );

        Map<int, OrderStreamEvent>? receivedEvents;

        final subscription = OrderUpdatesSubscription(
          watchOrders: () => controller.stream,
          onOrderUpdate: (events) {
            receivedEvents = Map<int, OrderStreamEvent>.from(events);
          },
        );

        subscription.start();

        final event = _event(
          orderId: 42,
          status: 'ready',
        );

        controller.add(event);

        await Future<void>.delayed(Duration.zero);

        expect(receivedEvents?.keys, {42});
        expect(receivedEvents?[42]?.orderId, 42);
        expect(receivedEvents?[42]?.status, 'ready');

        await subscription.dispose();
        await controller.close();
      },
    );

    test('stop cancels subscription and ignores pending updates', () async {
      final controller = StreamController<OrderStreamEvent>.broadcast(
        sync: true,
      );

      var updateCalls = 0;

      final subscription = OrderUpdatesSubscription(
        watchOrders: () => controller.stream,
        onOrderUpdate: (_) => updateCalls++,
      );

      subscription.start();

      controller.add(_orderEvent());

      // Stop before the scheduled microtask processes the event.
      await subscription.stop();

      await Future<void>.delayed(Duration.zero);

      expect(updateCalls, 0);
      expect(subscription.isActive, isFalse);
      expect(subscription.hasSubscription, isFalse);

      // Events after stop must not reach the callback.
      controller.add(_orderEvent());

      await Future<void>.delayed(Duration.zero);

      expect(updateCalls, 0);

      await subscription.dispose();
      await controller.close();
    });

    test('reconnect replaces the old subscription', () async {
      final oldController = StreamController<OrderStreamEvent>.broadcast(
        sync: true,
      );

      final newController = StreamController<OrderStreamEvent>.broadcast(
        sync: true,
      );

      var watchCalls = 0;
      var updateCalls = 0;

      final subscription = OrderUpdatesSubscription(
        watchOrders: () {
          watchCalls++;

          return watchCalls == 1 ? oldController.stream : newController.stream;
        },
        onOrderUpdate: (_) => updateCalls++,
      );

      subscription.start();

      expect(watchCalls, 1);

      await subscription.reconnect();

      expect(watchCalls, 2);
      expect(subscription.isActive, isTrue);
      expect(subscription.hasSubscription, isTrue);

      // The old stream must no longer deliver updates.
      oldController.add(_orderEvent());

      // The new stream must deliver updates.
      newController.add(_orderEvent());

      await Future<void>.delayed(Duration.zero);

      expect(updateCalls, 1);

      await subscription.dispose();

      await oldController.close();
      await newController.close();
    });

    test(
      'new generation event is delivered when old generation has a pending update',
      () async {
        final oldController = StreamController<OrderStreamEvent>.broadcast(
          sync: true,
        );

        final newController = StreamController<OrderStreamEvent>.broadcast(
          sync: true,
        );

        var watchCalls = 0;
        var updateCalls = 0;

        final subscription = OrderUpdatesSubscription(
          watchOrders: () {
            watchCalls++;

            return watchCalls == 1
                ? oldController.stream
                : newController.stream;
          },
          onOrderUpdate: (_) => updateCalls++,
        );

        subscription.start();

        // Schedule an update from the old generation.
        oldController.add(_orderEvent());

        // Reconnect before the scheduled callback is processed.
        await subscription.reconnect();

        // Send an update through the new generation.
        newController.add(_orderEvent());

        await Future<void>.delayed(Duration.zero);

        expect(watchCalls, 2);
        expect(updateCalls, 1);

        await subscription.dispose();

        await oldController.close();
        await newController.close();
      },
    );

    test(
      'a new generation keeps its event when stop and start happen before the old microtask',
      () async {
        final oldController = StreamController<OrderStreamEvent>.broadcast(
          sync: true,
        );

        final newController = StreamController<OrderStreamEvent>.broadcast(
          sync: true,
        );

        var watchCalls = 0;
        final delivered = <Map<int, OrderStreamEvent>>[];

        final subscription = OrderUpdatesSubscription(
          watchOrders: () {
            watchCalls++;

            return watchCalls == 1
                ? oldController.stream
                : newController.stream;
          },
          onOrderUpdate: (events) {
            delivered.add(Map<int, OrderStreamEvent>.from(events));
          },
        );

        subscription.start();

        oldController.add(
          _event(orderId: 10, status: 'preparing'),
        );

        // stop() invalidates the first generation synchronously before its
        // cancellation future completes. Start a new generation immediately,
        // while the old event's microtask is still pending.
        final stopFuture = subscription.stop();

        subscription.start();

        newController.add(
          _event(orderId: 20, status: 'ready'),
        );

        await stopFuture;
        await Future<void>.delayed(Duration.zero);

        expect(watchCalls, 2);
        expect(delivered, hasLength(1));
        expect(delivered.single.keys, {20});
        expect(delivered.single[20]?.status, 'ready');

        await subscription.dispose();

        await oldController.close();
        await newController.close();
      },
    );

    test(
      'preserves distinct order IDs in one burst and keeps the latest event',
      () async {
        final controller = StreamController<OrderStreamEvent>.broadcast(
          sync: true,
        );

        final delivered = <Map<int, OrderStreamEvent>>[];

        final subscription = OrderUpdatesSubscription(
          watchOrders: () => controller.stream,
          onOrderUpdate: (events) {
            delivered.add(Map<int, OrderStreamEvent>.from(events));
          },
        );

        subscription.start();

        controller
          ..add(_event(orderId: 10, status: 'preparing'))
          ..add(_event(orderId: 10, status: 'ready'))
          ..add(_event(orderId: 20, status: 'preparing'));

        await Future<void>.delayed(Duration.zero);

        expect(delivered, hasLength(1));
        expect(delivered.single.keys, {10, 20});

        // The latest event for order 10 must be preserved.
        expect(delivered.single[10]?.status, 'ready');

        // The event for order 20 must not be lost.
        expect(delivered.single[20]?.status, 'preparing');

        await subscription.dispose();
        await controller.close();
      },
    );

    test('retries are bounded by maxRetryAttempts', () async {
      final controllers = List.generate(
        3,
        (_) => StreamController<OrderStreamEvent>.broadcast(sync: true),
      );

      var watchCalls = 0;
      final retryAttempts = <int>[];

      final subscription = OrderUpdatesSubscription(
        watchOrders: () {
          final controller = controllers[watchCalls];
          watchCalls++;
          return controller.stream;
        },
        onOrderUpdate: (_) {},
        maxRetryAttempts: 2,
        retryDelayBuilder: (attempt) {
          retryAttempts.add(attempt);
          return Duration.zero;
        },
      );

      subscription.start();

      expect(watchCalls, 1);

      // First disconnection triggers retry 1.
      await controllers[0].close();

      await _waitUntil(() => watchCalls == 2);

      // Second disconnection triggers retry 2.
      await controllers[1].close();

      await _waitUntil(() => watchCalls == 3);

      // Third disconnection must not trigger another retry.
      await controllers[2].close();

      await Future<void>.delayed(
        const Duration(milliseconds: 20),
      );

      expect(watchCalls, 3);
      expect(retryAttempts, [0, 1]);

      await subscription.dispose();
    });

    for (final authCode in [
      'AUTHENTICATION_REQUIRED',
      'AUTH_USER_PROFILE_NOT_FOUND',
    ]) {
      test('$authCode does not trigger reconnection retries', () async {
        final controller = StreamController<OrderStreamEvent>.broadcast(
          sync: true,
        );

        var watchCalls = 0;
        final retryAttempts = <int>[];

        final subscription = OrderUpdatesSubscription(
          watchOrders: () {
            watchCalls++;
            return controller.stream;
          },
          onOrderUpdate: (_) {},
          retryDelayBuilder: (attempt) {
            retryAttempts.add(attempt);
            return Duration.zero;
          },
        );

        subscription.start();

        controller.addError(
          ServerFailure('Authentication error', code: authCode),
        );

        await Future<void>.delayed(
          const Duration(milliseconds: 30),
        );

        expect(watchCalls, 1);
        expect(retryAttempts, isEmpty);

        await subscription.dispose();
        await controller.close();
      });
    }
  });
}

OrderStreamEvent _orderEvent() {
  return OrderStreamEvent(
    type: 'status_changed',
    orderId: 10,
    status: 'preparing',
    updatedAt: DateTime.utc(2026, 12, 14),
  );
}

OrderStreamEvent _orderEventForId(int orderId) {
  return OrderStreamEvent(
    type: 'status_changed',
    orderId: orderId,
    status: 'preparing',
    updatedAt: DateTime.utc(2026, 12, 14),
  );
}

OrderStreamEvent _event({
  required int orderId,
  required String status,
}) {
  return OrderStreamEvent(
    type: 'status_changed',
    orderId: orderId,
    status: status,
    updatedAt: DateTime.now().toUtc(),
  );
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

    await Future<void>.delayed(
      const Duration(milliseconds: 5),
    );
  }
}
