import 'package:flutter_test/flutter_test.dart';
import 'package:meer_flutter/presentation/seller_products/logic/seller_products_pagination_coordinator.dart';

void main() {
  group('SellerProductsPaginationCoordinator', () {
    late SellerProductsPaginationCoordinator coordinator;

    setUp(() {
      coordinator = SellerProductsPaginationCoordinator();
    });

    test('starts with the initial pagination values', () {
      expect(coordinator.nextOffset, 0);
      expect(coordinator.generation, 0);
      expect(coordinator.isLoadingMore, isFalse);
    });

    test('invalidates previous requests and resets pagination', () {
      final request = coordinator.beginLoadMore(
        hasMore: true,
        stateIsLoadingMore: false,
      )!;

      coordinator.updateNextOffset(20);

      final newGeneration = coordinator.invalidate();

      expect(newGeneration, 1);
      expect(coordinator.nextOffset, 0);
      expect(coordinator.isLoadingMore, isFalse);
      expect(coordinator.isCurrentListRequest(0), isFalse);
      expect(coordinator.isCurrentListRequest(1), isTrue);
      expect(coordinator.ownsLoadMoreRequest(request), isFalse);
    });

    test('starts a request using the current offset', () {
      coordinator.updateNextOffset(40);

      final request = coordinator.beginLoadMore(
        hasMore: true,
        stateIsLoadingMore: false,
      );

      expect(request, isNotNull);
      expect(request!.offset, 40);
      expect(request.generation, 0);
      expect(request.requestId, 1);
      expect(coordinator.isLoadingMore, isTrue);
    });

    test('rejects requests when pagination cannot continue', () {
      expect(
        coordinator.beginLoadMore(
          hasMore: false,
          stateIsLoadingMore: false,
        ),
        isNull,
      );

      expect(
        coordinator.beginLoadMore(
          hasMore: true,
          stateIsLoadingMore: true,
        ),
        isNull,
      );

      expect(coordinator.isLoadingMore, isFalse);
    });

    test('prevents duplicate concurrent load-more requests', () {
      final firstRequest = coordinator.beginLoadMore(
        hasMore: true,
        stateIsLoadingMore: false,
      );

      final secondRequest = coordinator.beginLoadMore(
        hasMore: true,
        stateIsLoadingMore: false,
      );

      expect(firstRequest, isNotNull);
      expect(secondRequest, isNull);
      expect(coordinator.isLoadingMore, isTrue);
    });

    test('completes a request and releases its loading lock', () {
      final request = coordinator.beginLoadMore(
        hasMore: true,
        stateIsLoadingMore: false,
      )!;

      coordinator.completeLoadMore(request);

      expect(coordinator.isLoadingMore, isFalse);
      expect(coordinator.ownsLoadMoreRequest(request), isTrue);
    });

    test('an old request cannot unlock a newer request', () {
      final oldRequest = coordinator.beginLoadMore(
        hasMore: true,
        stateIsLoadingMore: false,
      )!;

      coordinator.invalidate();

      final newRequest = coordinator.beginLoadMore(
        hasMore: true,
        stateIsLoadingMore: false,
      )!;

      coordinator.completeLoadMore(oldRequest);

      expect(coordinator.isLoadingMore, isTrue);
      expect(coordinator.ownsLoadMoreRequest(oldRequest), isFalse);
      expect(coordinator.ownsLoadMoreRequest(newRequest), isTrue);

      coordinator.completeLoadMore(newRequest);

      expect(coordinator.isLoadingMore, isFalse);
    });

    test('updates offset without changing request ownership', () {
      final request = coordinator.beginLoadMore(
        hasMore: true,
        stateIsLoadingMore: false,
      )!;

      coordinator.updateNextOffset(60);

      expect(coordinator.nextOffset, 60);
      expect(coordinator.ownsLoadMoreRequest(request), isTrue);
    });
  });
}
