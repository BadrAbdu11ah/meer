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
}
