import 'package:flutter_test/flutter_test.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/order_details/logic/order_details_refresh_coordinator.dart';

void main() {
  group('OrderDetailsRefreshCoordinator', () {
    late OrderDetailsRefreshCoordinator coordinator;

    setUp(() {
      coordinator = OrderDetailsRefreshCoordinator();
    });

    test('tracks fetch and action operations', () {
      expect(coordinator.hasOperationInProgress, isFalse);

      coordinator.startFetch();
      expect(coordinator.isFetchInProgress, isTrue);
      expect(coordinator.hasOperationInProgress, isTrue);

      coordinator.finishFetch();
      expect(coordinator.hasOperationInProgress, isFalse);

      coordinator.startAction();
      expect(coordinator.isActionInProgress, isTrue);
      expect(coordinator.hasOperationInProgress, isTrue);

      coordinator.finishAction();
      expect(coordinator.hasOperationInProgress, isFalse);
    });

    test('consumes a manual refresh exactly once', () {
      coordinator.requestManualRefresh();

      expect(
        coordinator.consumePendingRefresh(
          orderId: 41,
          currentStatus: 'pending',
        ),
        isTrue,
      );

      expect(
        coordinator.consumePendingRefresh(
          orderId: 41,
          currentStatus: 'pending',
        ),
        isFalse,
      );
    });

    test(
      'clears manual refresh without clearing pending stream event',
      () {
        final event = _event(
          orderId: 41,
          status: 'preparing',
        );

        coordinator
          ..rememberStreamEvent(event)
          ..requestManualRefresh();

        coordinator.clearPendingManualRefresh();

        expect(coordinator.pendingStreamEvent, same(event));

        // الحدث يخص الطلب 41، لذلك لا ينبغي أن يطلب تحديث الطلب 42.
        // لو بقي طلب التحديث اليدوي، لكانت النتيجة true.
        expect(
          coordinator.consumePendingRefresh(
            orderId: 42,
            currentStatus: 'pending',
          ),
          isFalse,
        );
      },
    );

    test('refreshes when stream event status differs', () {
      coordinator.rememberStreamEvent(
        _event(orderId: 41, status: 'preparing'),
      );

      expect(
        coordinator.consumePendingRefresh(
          orderId: 41,
          currentStatus: 'pending',
        ),
        isTrue,
      );
    });

    test('does not refresh when current status already matches event', () {
      coordinator.rememberStreamEvent(
        _event(orderId: 41, status: 'preparing'),
      );

      expect(
        coordinator.consumePendingRefresh(
          orderId: 41,
          currentStatus: 'preparing',
        ),
        isFalse,
      );
    });

    test('ignores a stream event belonging to another order', () {
      coordinator.rememberStreamEvent(
        _event(orderId: 41, status: 'preparing'),
      );

      expect(
        coordinator.consumePendingRefresh(
          orderId: 42,
          currentStatus: 'pending',
        ),
        isFalse,
      );
    });

    test(
      'preserves manual refresh when stream event belongs to another order',
      () {
        coordinator
          ..rememberStreamEvent(
            _event(orderId: 41, status: 'preparing'),
          )
          ..requestManualRefresh();

        expect(
          coordinator.consumePendingRefresh(
            orderId: 42,
            currentStatus: 'pending',
          ),
          isTrue,
        );
      },
    );

    test('keeps the newest event for the same order', () {
      coordinator
        ..rememberStreamEvent(
          _event(
            orderId: 41,
            status: 'preparing',
            updatedAt: DateTime.utc(2026, 1, 1, 10),
          ),
        )
        ..rememberStreamEvent(
          _event(
            orderId: 41,
            status: 'ready',
            updatedAt: DateTime.utc(2026, 1, 1, 11),
          ),
        );

      expect(coordinator.pendingStreamEvent?.status, 'ready');

      expect(
        coordinator.consumePendingRefresh(
          orderId: 41,
          currentStatus: 'preparing',
        ),
        isTrue,
      );
    });

    test('does not replace a newer event with an older event', () {
      coordinator
        ..rememberStreamEvent(
          _event(
            orderId: 41,
            status: 'ready',
            updatedAt: DateTime.utc(2026, 1, 1, 11),
          ),
        )
        ..rememberStreamEvent(
          _event(
            orderId: 41,
            status: 'preparing',
            updatedAt: DateTime.utc(2026, 1, 1, 10),
          ),
        );

      expect(coordinator.pendingStreamEvent?.status, 'ready');
    });

    test('clears pending stream event', () {
      coordinator.rememberStreamEvent(
        _event(orderId: 41, status: 'preparing'),
      );

      coordinator.clearPendingStreamEvent();

      expect(coordinator.pendingStreamEvent, isNull);
    });

    test('clears all pending requests', () {
      coordinator
        ..rememberStreamEvent(
          _event(orderId: 41, status: 'preparing'),
        )
        ..requestManualRefresh();

      coordinator.clearPendingRequests();

      expect(coordinator.pendingStreamEvent, isNull);

      expect(
        coordinator.consumePendingRefresh(
          orderId: 41,
          currentStatus: 'pending',
        ),
        isFalse,
      );
    });

    test('event refresh is required when current presentation is absent', () {
      coordinator.rememberStreamEvent(
        _event(orderId: 41, status: 'preparing'),
      );

      expect(
        coordinator.consumePendingRefresh(
          orderId: 41,
          currentStatus: null,
        ),
        isTrue,
      );
    });
  });
}

OrderStreamEvent _event({
  required int orderId,
  required String status,
  DateTime? updatedAt,
}) {
  return OrderStreamEvent(
    type: 'status_changed',
    orderId: orderId,
    status: status,
    updatedAt: updatedAt ?? DateTime.utc(2026, 1, 1),
  );
}
