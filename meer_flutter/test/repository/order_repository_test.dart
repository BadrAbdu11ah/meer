import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/repository/order_repository.dart';

void main() {
  test('preserves a typed order creation error', () async {
    final exception = MeerException(
      code: 'ORDER_PRODUCT_UNAVAILABLE',
      message: 'أحد المنتجات غير متاح للبيع حاليًا.',
    );
    final repository = OrderRepository(
      createOrderCall: (_, _, _, _, _) async => throw exception,
    );

    final result = await repository.createOrder(
      items: [OrderItemRequest(productId: 1, quantity: 1)],
      fulfillmentMethod: 'pickup',
    );
    final failure = result.fold((value) => value, (_) => null);

    expect(failure, isA<ServerFailure>());
    expect(failure?.code, 'ORDER_PRODUCT_UNAVAILABLE');
    expect(failure?.message, 'أحد المنتجات غير متاح للبيع حاليًا.');
  });

  group('watchMyOrderUpdates', () {
    test('forwards order stream events unchanged', () async {
      final controller = StreamController<OrderStreamEvent>();
      final repository = OrderRepository(
        watchMyOrderUpdatesCall: () => controller.stream,
      );
      final event = OrderStreamEvent(
        type: 'status_changed',
        orderId: 42,
        status: 'preparing',
        updatedAt: DateTime.utc(2026, 5, 1),
      );

      final firstEvent = repository.watchMyOrderUpdates().first;
      controller.add(event);

      expect(await firstEvent, same(event));
      await controller.close();
    });

    test('maps asynchronous stream errors consistently', () async {
      final controller = StreamController<OrderStreamEvent>();
      final repository = OrderRepository(
        watchMyOrderUpdatesCall: () => controller.stream,
      );

      final expectation = expectLater(
        repository.watchMyOrderUpdates(),
        emitsError(
          isA<ServerFailure>()
              .having(
                (failure) => failure.message,
                'message',
                'انقطع الاتصال بتحديثات الطلبات.',
              )
              .having((failure) => failure.code, 'code', isNull),
        ),
      );

      controller.addError(StateError('internal socket state 10.0.0.8'));
      await controller.close();
      await expectation;
    });

    test('maps network stream errors to OfflineFailure', () async {
      final controller = StreamController<OrderStreamEvent>();
      final repository = OrderRepository(
        watchMyOrderUpdatesCall: () => controller.stream,
      );

      final expectation = expectLater(
        repository.watchMyOrderUpdates(),
        emitsError(isA<OfflineFailure>()),
      );

      controller.addError(const ServerpodClientNetworkException('offline'));
      await controller.close();
      await expectation;
    });

    test('maps synchronous stream creation errors to Failure', () async {
      final repository = OrderRepository(
        watchMyOrderUpdatesCall: () => throw MeerException(
          code: 'AUTH_REQUIRED',
          message: 'يرجى تسجيل الدخول أولاً.',
        ),
      );

      await expectLater(
        repository.watchMyOrderUpdates(),
        emitsError(
          isA<ServerFailure>()
              .having((failure) => failure.code, 'code', 'AUTH_REQUIRED')
              .having(
                (failure) => failure.message,
                'message',
                'يرجى تسجيل الدخول أولاً.',
              ),
        ),
      );
    });
  });
}
