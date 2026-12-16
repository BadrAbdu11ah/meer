import 'package:flutter_test/flutter_test.dart';
import 'package:meer_flutter/presentation/chat/logic/chat_read_coordinator.dart';

void main() {
  group('ChatReadCoordinator', () {
    test('fires a scheduled request after the throttle duration', () async {
      final requests = <ChatReadRequest>[];

      final coordinator = ChatReadCoordinator(
        onRequestReady: requests.add,
        throttleDuration: const Duration(milliseconds: 30),
      );
      addTearDown(coordinator.dispose);

      coordinator.schedule(orderId: 10, generation: 1);

      expect(requests, isEmpty);

      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(
        requests,
        [
          const ChatReadRequest(orderId: 10, generation: 1),
        ],
      );
    });

    test('coalesces requests during the same throttle window', () async {
      final requests = <ChatReadRequest>[];

      final coordinator = ChatReadCoordinator(
        onRequestReady: requests.add,
        throttleDuration: const Duration(milliseconds: 40),
      );
      addTearDown(coordinator.dispose);

      coordinator.schedule(orderId: 10, generation: 1);

      await Future<void>.delayed(const Duration(milliseconds: 5));

      coordinator.schedule(orderId: 10, generation: 1);
      coordinator.schedule(orderId: 10, generation: 2);

      await Future<void>.delayed(const Duration(milliseconds: 60));

      expect(
        requests,
        [
          const ChatReadRequest(orderId: 10, generation: 2),
        ],
      );
    });

    test('coalesces requests received while a request is running', () async {
      final requests = <ChatReadRequest>[];

      final coordinator = ChatReadCoordinator(
        onRequestReady: requests.add,
        throttleDuration: const Duration(milliseconds: 30),
      );
      addTearDown(coordinator.dispose);

      coordinator.schedule(orderId: 10, generation: 1);

      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(
        coordinator.acceptScheduledRequest(
          orderId: 10,
          generation: 1,
        ),
        isTrue,
      );

      expect(
        coordinator.tryStartRequest(
          orderId: 10,
          generation: 1,
        ),
        isTrue,
      );

      coordinator.schedule(orderId: 10, generation: 2);
      coordinator.schedule(orderId: 20, generation: 3);

      expect(requests, hasLength(1));

      coordinator.completeRequest();

      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(
        requests,
        [
          const ChatReadRequest(orderId: 10, generation: 1),
          const ChatReadRequest(orderId: 20, generation: 3),
        ],
      );
    });

    test('completing a request schedules the latest pending request', () async {
      final requests = <ChatReadRequest>[];

      final coordinator = ChatReadCoordinator(
        onRequestReady: requests.add,
        throttleDuration: const Duration(milliseconds: 30),
      );
      addTearDown(coordinator.dispose);

      coordinator.schedule(orderId: 10, generation: 1);

      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(
        coordinator.acceptScheduledRequest(
          orderId: 10,
          generation: 1,
        ),
        isTrue,
      );

      expect(
        coordinator.tryStartRequest(
          orderId: 10,
          generation: 1,
        ),
        isTrue,
      );

      coordinator.schedule(orderId: 20, generation: 2);

      coordinator.completeRequest();

      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(
        requests,
        [
          const ChatReadRequest(orderId: 10, generation: 1),
          const ChatReadRequest(orderId: 20, generation: 2),
        ],
      );
    });

    test('cancel clears scheduled and pending requests', () async {
      final requests = <ChatReadRequest>[];

      final coordinator = ChatReadCoordinator(
        onRequestReady: requests.add,
        throttleDuration: const Duration(milliseconds: 30),
      );
      addTearDown(coordinator.dispose);

      // Start the first request.
      coordinator.schedule(orderId: 10, generation: 1);

      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(
        coordinator.acceptScheduledRequest(
          orderId: 10,
          generation: 1,
        ),
        isTrue,
      );

      expect(
        coordinator.tryStartRequest(
          orderId: 10,
          generation: 1,
        ),
        isTrue,
      );

      // Keep another request pending.
      coordinator.schedule(orderId: 20, generation: 2);

      coordinator.cancel();
      coordinator.completeRequest();

      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(requests, hasLength(1));
    });

    test('cancelled timer does not invoke its callback', () async {
      final requests = <ChatReadRequest>[];

      final coordinator = ChatReadCoordinator(
        onRequestReady: requests.add,
        throttleDuration: const Duration(milliseconds: 30),
      );
      addTearDown(coordinator.dispose);

      coordinator.schedule(orderId: 10, generation: 1);
      coordinator.cancel();

      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(requests, isEmpty);
    });

    test('cancel invalidates an already dispatched request', () async {
      final requests = <ChatReadRequest>[];

      final coordinator = ChatReadCoordinator(
        onRequestReady: requests.add,
        throttleDuration: const Duration(milliseconds: 30),
      );
      addTearDown(coordinator.dispose);

      coordinator.schedule(orderId: 10, generation: 1);

      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(requests, hasLength(1));

      coordinator.cancel();

      expect(
        coordinator.acceptScheduledRequest(
          orderId: 10,
          generation: 1,
        ),
        isFalse,
      );
    });

    test(
      'keeps a new request pending while a dispatched request awaits handling',
      () async {
        final requests = <ChatReadRequest>[];

        final coordinator = ChatReadCoordinator(
          onRequestReady: requests.add,
          throttleDuration: const Duration(milliseconds: 30),
        );
        addTearDown(coordinator.dispose);

        coordinator.schedule(orderId: 10, generation: 1);

        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(requests, hasLength(1));

        // A new request arrives before ChatBloc handles the dispatched event.
        coordinator.schedule(orderId: 20, generation: 2);

        expect(
          coordinator.acceptScheduledRequest(
            orderId: 10,
            generation: 1,
          ),
          isTrue,
        );

        expect(
          coordinator.tryStartRequest(
            orderId: 10,
            generation: 1,
          ),
          isTrue,
        );

        coordinator.completeRequest();

        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(
          requests,
          [
            const ChatReadRequest(orderId: 10, generation: 1),
            const ChatReadRequest(orderId: 20, generation: 2),
          ],
        );
      },
    );

    test(
      'preserves in-flight request when cancelled and schedules the new conversation',
      () async {
        final requests = <ChatReadRequest>[];

        final coordinator = ChatReadCoordinator(
          onRequestReady: requests.add,
          throttleDuration: const Duration(milliseconds: 30),
        );
        addTearDown(coordinator.dispose);

        coordinator.schedule(orderId: 10, generation: 1);

        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(
          coordinator.acceptScheduledRequest(
            orderId: 10,
            generation: 1,
          ),
          isTrue,
        );

        expect(
          coordinator.tryStartRequest(
            orderId: 10,
            generation: 1,
          ),
          isTrue,
        );

        // The conversation changes while the first RPC is still running.
        coordinator.cancel();

        coordinator.schedule(orderId: 20, generation: 2);

        // The active request must not be treated as completed.
        expect(
          coordinator.tryStartRequest(
            orderId: 30,
            generation: 3,
          ),
          isFalse,
        );

        coordinator.completeRequest();

        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(
          requests,
          [
            const ChatReadRequest(orderId: 10, generation: 1),
            const ChatReadRequest(orderId: 30, generation: 3),
          ],
        );
      },
    );
  });
}
