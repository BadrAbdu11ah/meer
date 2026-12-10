import 'package:flutter_test/flutter_test.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/repository/product_repository.dart';

void main() {
  test('preserves a typed availability error', () async {
    final exception = MeerException(
      code: 'PRODUCT_NOT_FOUND',
      message: 'المنتج غير موجود.',
    );
    final repository = ProductRepository(
      toggleProductAvailabilityCall: (_, _) async => throw exception,
    );

    final result = await repository.toggleProductAvailability(
      productId: 17,
      isAvailable: false,
    );
    final failure = result.fold((value) => value, (_) => null);

    expect(failure, isA<ServerFailure>());
    expect(failure?.code, 'PRODUCT_NOT_FOUND');
    expect(failure?.message, 'المنتج غير موجود.');
  });

  test('preserves a typed delete error', () async {
    final exception = MeerException(
      code: 'PRODUCT_HAS_ORDER_HISTORY',
      message: 'لا يمكن حذف منتج مرتبط بطلب سابق.',
    );
    final repository = ProductRepository(
      deleteProductCall: (_) async => throw exception,
    );

    final result = await repository.deleteProduct(17);
    final failure = result.fold((value) => value, (_) => null);

    expect(failure, isA<ServerFailure>());
    expect(failure?.code, 'PRODUCT_HAS_ORDER_HISTORY');
    expect(failure?.message, 'لا يمكن حذف منتج مرتبط بطلب سابق.');
  });

  test('keeps the existing false-result fallback', () async {
    final repository = ProductRepository(
      deleteProductCall: (_) async => false,
    );

    final result = await repository.deleteProduct(17);
    final failure = result.fold((value) => value, (_) => null);

    expect(failure?.message, 'المنتج غير موجود أو سبق حذفه.');
    expect(failure?.code, isNull);
  });

  test('passes pagination parameters and maps a product page', () async {
    final api = _FakeProductApi();
    final product = Product(
      sellerId: 1,
      name: 'منتج',
      price: 10,
      isAvailable: true,
      createdAt: DateTime.utc(2026),
    );
    api.presentationPage = ProductPresentationPage(
      items: [
        ProductPresentation(product: product, sellerName: 'أسرة'),
      ],
      hasMore: true,
      nextOffset: 20,
    );
    final repository = ProductRepository(api: api);

    final result = await repository.getAllAvailableProducts(
      MeerCity.madinah,
      limit: 20,
      offset: 0,
    );
    final page = result.fold((_) => null, (value) => value);

    expect(api.presentationRequests, [
      (MeerCity.madinah, 20, 0),
    ]);
    expect(page?.items, hasLength(1));
    expect(page?.hasMore, isTrue);
    expect(page?.nextOffset, 20);
  });
}

class _FakeProductApi implements ProductApi {
  ProductPresentationPage? presentationPage;
  final List<(MeerCity, int, int)> presentationRequests = [];

  @override
  Future<ProductPresentationPage> getAllAvailableProducts(
    MeerCity city, {
    required int limit,
    required int offset,
  }) async {
    presentationRequests.add((city, limit, offset));
    return presentationPage ??
        ProductPresentationPage(
          items: [],
          hasMore: false,
          nextOffset: null,
        );
  }

  @override
  Future<ProductPage> getProductsBySeller(
    int sellerId, {
    required int limit,
    required int offset,
  }) async {
    return ProductPage(items: [], hasMore: false, nextOffset: null);
  }

  @override
  Future<ProductPage> getMyProducts({
    required int limit,
    required int offset,
  }) async {
    return ProductPage(items: [], hasMore: false, nextOffset: null);
  }
}
