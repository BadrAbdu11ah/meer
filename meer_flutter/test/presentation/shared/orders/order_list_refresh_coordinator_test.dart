import 'package:flutter_test/flutter_test.dart';
import 'package:meer_flutter/presentation/shared/orders/order_list_refresh_coordinator.dart';

void main() {
  group('OrderListRefreshCoordinator', () {
    late OrderListRefreshCoordinator coordinator;

    setUp(() {
      coordinator = OrderListRefreshCoordinator();
    });

    test('starts with no fetch in progress', () {
      expect(coordinator.isFetchInProgress, isFalse);
    });

    test('tracks fetch lifecycle', () {
      final generation = coordinator.startFetch();

      expect(coordinator.isFetchInProgress, isTrue);

      expect(coordinator.finishFetch(generation), isFalse);
      expect(coordinator.isFetchInProgress, isFalse);
    });

    test('coalesces multiple deferred stream refreshes', () {
      final generation = coordinator.startFetch();

      coordinator
        ..deferStreamRefresh()
        ..deferStreamRefresh()
        ..deferStreamRefresh();

      expect(coordinator.finishFetch(generation), isTrue);
      expect(coordinator.isFetchInProgress, isFalse);

      // The pending refresh is consumed only once.
      expect(coordinator.finishFetch(generation), isFalse);
    });

    test('stale fetch cannot finish a newer fetch', () {
      final firstGeneration = coordinator.startFetch();

      coordinator.deferStreamRefresh();

      final secondGeneration = coordinator.startFetch();

      expect(
        coordinator.finishFetch(firstGeneration),
        isFalse,
      );
      expect(coordinator.isFetchInProgress, isTrue);

      // The pending refresh belongs to the coordinator and is consumed
      // when the latest fetch finishes.
      expect(
        coordinator.finishFetch(secondGeneration),
        isTrue,
      );
      expect(coordinator.isFetchInProgress, isFalse);
    });

    test('clears a pending stream refresh', () {
      final generation = coordinator.startFetch();

      coordinator.deferStreamRefresh();
      coordinator.clearPendingStreamRefresh();

      expect(coordinator.finishFetch(generation), isFalse);
    });

    test('invalidate clears state and makes old generations stale', () {
      final generation = coordinator.startFetch();

      coordinator
        ..deferStreamRefresh()
        ..invalidate();

      expect(coordinator.isFetchInProgress, isFalse);
      expect(
        coordinator.finishFetch(generation),
        isFalse,
      );
    });
  });
}
