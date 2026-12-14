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
        onOrderUpdate: () {},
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
        onOrderUpdate: () => updateCalls++,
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

    test('stop cancels subscription and ignores pending updates', () async {
      final controller = StreamController<OrderStreamEvent>.broadcast(
        sync: true,
      );

      var updateCalls = 0;

      final subscription = OrderUpdatesSubscription(
        watchOrders: () => controller.stream,
        onOrderUpdate: () => updateCalls++,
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
        onOrderUpdate: () => updateCalls++,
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
          onOrderUpdate: () => updateCalls++,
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
        onOrderUpdate: () {},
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
          onOrderUpdate: () {},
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
