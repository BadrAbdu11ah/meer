import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/presentation/seller_details/bloc/seller_details_bloc.dart';
import 'package:meer_flutter/repository/product_repository.dart';
import 'package:meer_flutter/repository/seller_repository.dart';

void main() {
  group('SellerDetailsBloc pagination concurrency', () {
    late _FakeSellerRepository sellerRepository;
    late _FakeProductRepository productRepository;
    late SellerDetailsBloc bloc;

    setUp(() {
      sellerRepository = _FakeSellerRepository();
      productRepository = _FakeProductRepository();

      bloc = SellerDetailsBloc(
        sellerRepository,
        productRepository,
      );
    });

    tearDown(() async {
      await bloc.close();
    });

    test('ignores an old seller information result', () async {
      bloc.add(
        const SellerDetailsEvent.loadRequested(sellerId: 1),
      );

      final oldSellerCall = await _waitForSellerCall(
        sellerRepository,
        0,
      );

      bloc.add(
        const SellerDetailsEvent.loadRequested(sellerId: 2),
      );

      final currentSellerCall = await _waitForSellerCall(
        sellerRepository,
        1,
      );

      currentSellerCall.completer.complete(
        Right(_seller(2)),
      );

      final currentProductsCall = await _waitForProductCall(
        productRepository,
        0,
      );

      final loadedState = _waitForState(
        bloc,
        (state) => _sellerId(state) == 2 && _productIds(state).contains(20),
      );

      currentProductsCall.completer.complete(
        Right(
          _page([
            _product(20),
          ]),
        ),
      );

      await loadedState;

      // The old seller information arrives after seller 2 is loaded.
      oldSellerCall.completer.complete(
        Right(_seller(1)),
      );

      await Future<void>.delayed(Duration.zero);

      expect(_sellerId(bloc.state), 2);
      expect(_productIds(bloc.state), [20]);

      // The stale seller request must not trigger a products request.
      expect(productRepository.calls, hasLength(1));
    });

    test('ignores an old seller products result', () async {
      bloc.add(
        const SellerDetailsEvent.loadRequested(sellerId: 1),
      );

      final oldSellerCall = await _waitForSellerCall(
        sellerRepository,
        0,
      );

      oldSellerCall.completer.complete(
        Right(_seller(1)),
      );

      final oldProductsCall = await _waitForProductCall(
        productRepository,
        0,
      );

      bloc.add(
        const SellerDetailsEvent.loadRequested(sellerId: 2),
      );

      final currentSellerCall = await _waitForSellerCall(
        sellerRepository,
        1,
      );

      currentSellerCall.completer.complete(
        Right(_seller(2)),
      );

      final currentProductsCall = await _waitForProductCall(
        productRepository,
        1,
      );

      final loadedState = _waitForState(
        bloc,
        (state) => _sellerId(state) == 2 && _productIds(state).contains(20),
      );

      currentProductsCall.completer.complete(
        Right(
          _page([
            _product(20),
          ]),
        ),
      );

      await loadedState;

      // The first seller's products arrive too late.
      oldProductsCall.completer.complete(
        Right(
          _page([
            _product(10),
          ]),
        ),
      );

      await Future<void>.delayed(Duration.zero);

      expect(_sellerId(bloc.state), 2);
      expect(_productIds(bloc.state), [20]);
    });

    test('an old load-more request cannot unlock a newer request', () async {
      bloc.add(
        const SellerDetailsEvent.loadRequested(sellerId: 1),
      );

      final firstSellerCall = await _waitForSellerCall(
        sellerRepository,
        0,
      );

      firstSellerCall.completer.complete(
        Right(_seller(1)),
      );

      final firstProductsCall = await _waitForProductCall(
        productRepository,
        0,
      );

      final firstLoadedState = _waitForState(
        bloc,
        (state) => _sellerId(state) == 1 && _productIds(state).contains(100),
      );

      firstProductsCall.completer.complete(
        Right(
          _page(
            [_product(100)],
            hasMore: true,
            nextOffset: 20,
          ),
        ),
      );

      await firstLoadedState;

      // Start loading more products for seller 1.
      bloc.add(
        const SellerDetailsEvent.loadMoreRequested(),
      );

      final oldLoadMore = await _waitForProductCall(
        productRepository,
        1,
      );

      // Switch to seller 2 while seller 1's request is pending.
      bloc.add(
        const SellerDetailsEvent.loadRequested(sellerId: 2),
      );

      final secondSellerCall = await _waitForSellerCall(
        sellerRepository,
        1,
      );

      secondSellerCall.completer.complete(
        Right(_seller(2)),
      );

      final secondProductsCall = await _waitForProductCall(
        productRepository,
        2,
      );

      final secondLoadedState = _waitForState(
        bloc,
        (state) => _sellerId(state) == 2 && _productIds(state).contains(200),
      );

      secondProductsCall.completer.complete(
        Right(
          _page(
            [_product(200)],
            hasMore: true,
            nextOffset: 20,
          ),
        ),
      );

      await secondLoadedState;

      // Start loading more products for seller 2.
      bloc.add(
        const SellerDetailsEvent.loadMoreRequested(),
      );

      final newLoadMore = await _waitForProductCall(
        productRepository,
        3,
      );

      final loadingState = _waitForState(
        bloc,
        (state) => _isLoadingMore(state),
      );

      await loadingState;

      // Seller 1's old request finishes while seller 2 is loading.
      oldLoadMore.completer.complete(
        Right(
          _page([
            _product(101),
          ]),
        ),
      );

      await Future<void>.delayed(Duration.zero);

      expect(_sellerId(bloc.state), 2);
      expect(_isLoadingMore(bloc.state), isTrue);
      expect(_productIds(bloc.state), [200]);

      // A duplicate request must not start.
      bloc.add(
        const SellerDetailsEvent.loadMoreRequested(),
      );

      await Future<void>.delayed(Duration.zero);

      expect(productRepository.calls, hasLength(4));

      final finalLoadedState = _waitForState(
        bloc,
        (state) =>
            _sellerId(state) == 2 &&
            !_isLoadingMore(state) &&
            _productIds(state).contains(202),
      );

      newLoadMore.completer.complete(
        Right(
          _page(
            [_product(202)],
            hasMore: false,
          ),
        ),
      );

      await finalLoadedState;

      expect(_productIds(bloc.state), [200, 202]);
      expect(_sellerId(bloc.state), 2);
      expect(_isLoadingMore(bloc.state), isFalse);
    });

    test('releases the loading lock after a Failure response', () async {
      await _loadSellerWithProducts(
        bloc,
        sellerRepository,
        productRepository,
        sellerId: 3,
        productId: 300,
      );

      bloc.add(
        const SellerDetailsEvent.loadMoreRequested(),
      );

      final failedCall = await _waitForProductCall(
        productRepository,
        1,
      );

      final failedState = _waitForState(
        bloc,
        (state) => !_isLoadingMore(state) && _error(state) != null,
      );

      failedCall.completer.complete(
        Left(
          const ServerFailure('تعذر تحميل المنتجات'),
        ),
      );

      await failedState;

      expect(_sellerId(bloc.state), 3);
      expect(_productIds(bloc.state), [300]);
      expect(_isLoadingMore(bloc.state), isFalse);
      expect(_hasMore(bloc.state), isTrue);

      // Retry should work after the failure.
      bloc.add(
        const SellerDetailsEvent.loadMoreRequested(),
      );

      final retryCall = await _waitForProductCall(
        productRepository,
        2,
      );

      final retryLoadedState = _waitForState(
        bloc,
        (state) => !_isLoadingMore(state) && _productIds(state).contains(301),
      );

      retryCall.completer.complete(
        Right(
          _page(
            [_product(301)],
            hasMore: false,
          ),
        ),
      );

      await retryLoadedState;

      expect(_productIds(bloc.state), [300, 301]);
      expect(_error(bloc.state), isNull);
    });

    test('releases the loading lock after an unexpected exception', () async {
      await _loadSellerWithProducts(
        bloc,
        sellerRepository,
        productRepository,
        sellerId: 4,
        productId: 400,
      );

      bloc.add(
        const SellerDetailsEvent.loadMoreRequested(),
      );

      final failedCall = await _waitForProductCall(
        productRepository,
        1,
      );

      final failedState = _waitForState(
        bloc,
        (state) => !_isLoadingMore(state) && _error(state) != null,
      );

      failedCall.completer.completeError(
        StateError('Unexpected product repository error'),
      );

      await failedState;

      expect(_productIds(bloc.state), [400]);
      expect(_isLoadingMore(bloc.state), isFalse);
      expect(_hasMore(bloc.state), isTrue);

      // Verify that the lock was released and retry is possible.
      bloc.add(
        const SellerDetailsEvent.loadMoreRequested(),
      );

      final retryCall = await _waitForProductCall(
        productRepository,
        2,
      );

      final retryLoadedState = _waitForState(
        bloc,
        (state) => !_isLoadingMore(state) && _productIds(state).contains(401),
      );

      retryCall.completer.complete(
        Right(
          _page(
            [_product(401)],
            hasMore: false,
          ),
        ),
      );

      await retryLoadedState;

      expect(_productIds(bloc.state), [400, 401]);
    });
  });
}

class _FakeSellerRepository extends SellerRepository {
  final List<_SellerCall> calls = [];

  @override
  Future<Either<Failure, SellerPublicInfo>> getPublicSellerInfo({
    required int sellerId,
  }) {
    final call = _SellerCall(sellerId);
    calls.add(call);
    return call.completer.future;
  }
}

class _FakeProductRepository extends ProductRepository {
  _FakeProductRepository() : super(api: _UnusedProductApi());

  final List<_ProductCall> calls = [];

  @override
  Future<Either<Failure, ProductPage>> getProductsBySeller(
    int sellerId, {
    int limit = 20,
    int offset = 0,
  }) {
    final call = _ProductCall(
      sellerId: sellerId,
      limit: limit,
      offset: offset,
    );

    calls.add(call);
    return call.completer.future;
  }
}

class _UnusedProductApi implements ProductApi {
  @override
  Future<ProductPresentationPage> getAllAvailableProducts(
    MeerCity city, {
    required int limit,
    required int offset,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<ProductPage> getProductsBySeller(
    int sellerId, {
    required int limit,
    required int offset,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<ProductPage> getMyProducts({
    required int limit,
    required int offset,
  }) {
    throw UnimplementedError();
  }
}

class _SellerCall {
  _SellerCall(this.sellerId);

  final int sellerId;

  final Completer<Either<Failure, SellerPublicInfo>> completer =
      Completer<Either<Failure, SellerPublicInfo>>();
}

class _ProductCall {
  _ProductCall({
    required this.sellerId,
    required this.limit,
    required this.offset,
  });

  final int sellerId;
  final int limit;
  final int offset;

  final Completer<Either<Failure, ProductPage>> completer =
      Completer<Either<Failure, ProductPage>>();
}

Future<_SellerCall> _waitForSellerCall(
  _FakeSellerRepository repository,
  int index,
) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    if (repository.calls.length > index) {
      return repository.calls[index];
    }

    await Future<void>.delayed(Duration.zero);
  }

  throw StateError('Seller request $index was not started.');
}

Future<_ProductCall> _waitForProductCall(
  _FakeProductRepository repository,
  int index,
) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    if (repository.calls.length > index) {
      return repository.calls[index];
    }

    await Future<void>.delayed(Duration.zero);
  }

  throw StateError('Product request $index was not started.');
}

Future<SellerDetailsState> _waitForState(
  SellerDetailsBloc bloc,
  bool Function(SellerDetailsState state) predicate,
) {
  if (predicate(bloc.state)) {
    return Future.value(bloc.state);
  }

  return bloc.stream.firstWhere(predicate);
}

Future<void> _loadSellerWithProducts(
  SellerDetailsBloc bloc,
  _FakeSellerRepository sellerRepository,
  _FakeProductRepository productRepository, {
  required int sellerId,
  required int productId,
}) async {
  bloc.add(
    SellerDetailsEvent.loadRequested(sellerId: sellerId),
  );

  final sellerCall = await _waitForSellerCall(
    sellerRepository,
    0,
  );

  sellerCall.completer.complete(
    Right(_seller(sellerId)),
  );

  final productsCall = await _waitForProductCall(
    productRepository,
    0,
  );

  final loadedState = _waitForState(
    bloc,
    (state) =>
        _sellerId(state) == sellerId && _productIds(state).contains(productId),
  );

  productsCall.completer.complete(
    Right(
      _page(
        [_product(productId)],
        hasMore: true,
        nextOffset: 20,
      ),
    ),
  );

  await loadedState;
}

SellerPublicInfo _seller(int id) {
  return SellerPublicInfo(
    sellerId: id,
    storeName: 'Seller $id',
    offersDelivery: false,
    deliveryFee: 0,
  );
}

Product _product(int id) {
  return Product(
    id: id,
    sellerId: 1,
    name: 'Product $id',
    price: 10,
    isAvailable: true,
    createdAt: DateTime.utc(2026, 1, 1),
  );
}

ProductPage _page(
  List<Product> items, {
  bool hasMore = false,
  int? nextOffset,
}) {
  return ProductPage(
    items: items,
    hasMore: hasMore,
    nextOffset: nextOffset,
  );
}

int? _sellerId(SellerDetailsState state) {
  return state.maybeWhen(
    loaded: (seller, products, hasMore, isLoadingMore, error) =>
        seller.sellerId,
    orElse: () => null,
  );
}

List<int?> _productIds(SellerDetailsState state) {
  return state.maybeWhen(
    loaded: (seller, products, hasMore, isLoadingMore, error) =>
        products.map((product) => product.id).toList(),
    orElse: () => <int?>[],
  );
}

bool _isLoadingMore(SellerDetailsState state) {
  return state.maybeWhen(
    loaded: (seller, products, hasMore, isLoadingMore, error) => isLoadingMore,
    orElse: () => false,
  );
}

bool _hasMore(SellerDetailsState state) {
  return state.maybeWhen(
    loaded: (seller, products, hasMore, isLoadingMore, error) => hasMore,
    orElse: () => false,
  );
}

String? _error(SellerDetailsState state) {
  return state.maybeWhen(
    loaded: (seller, products, hasMore, isLoadingMore, error) => error,
    orElse: () => null,
  );
}
