import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/presentation/seller_products/bloc/seller_products_bloc.dart';
import 'package:meer_flutter/repository/product_repository.dart';

void main() {
  group('SellerProductsBloc pagination concurrency', () {
    late _FakeProductRepository repository;
    late SellerProductsBloc bloc;

    setUp(() {
      repository = _FakeProductRepository();
      bloc = SellerProductsBloc(repository);
    });

    tearDown(() async {
      await bloc.close();
    });

    test('ignores an old first-page result after refresh', () async {
      bloc.add(const SellerProductsEvent.started());

      final oldRequest = await _waitForPageCall(repository, 0);

      bloc.add(const SellerProductsEvent.refreshRequested());

      final currentRequest = await _waitForPageCall(repository, 1);

      final loadedState = _waitForState(
        bloc,
        (state) => _productIds(state).contains(2),
      );

      currentRequest.completer.complete(
        Right(_page([_product(2)])),
      );

      await loadedState;

      oldRequest.completer.complete(
        Right(_page([_product(1)])),
      );

      await Future<void>.delayed(Duration.zero);

      expect(_productIds(bloc.state), [2]);
    });

    test('an old load-more request cannot unlock a newer request', () async {
      await _loadFirstPage(
        bloc,
        repository,
        productId: 10,
        hasMore: true,
      );

      // Start loading another page.
      bloc.add(const SellerProductsEvent.loadMoreRequested());

      final oldRequest = await _waitForPageCall(repository, 1);

      // Refresh invalidates the old pagination request.
      bloc.add(const SellerProductsEvent.refreshRequested());

      final refreshRequest = await _waitForPageCall(repository, 2);

      final refreshedState = _waitForState(
        bloc,
        (state) => _productIds(state).contains(12),
      );

      refreshRequest.completer.complete(
        Right(
          _page(
            [_product(12)],
            hasMore: true,
            nextOffset: 20,
          ),
        ),
      );

      await refreshedState;

      // A new pagination request must now be allowed.
      bloc.add(const SellerProductsEvent.loadMoreRequested());

      final newRequest = await _waitForPageCall(repository, 3);

      final loadingState = _waitForState(
        bloc,
        (state) => _isLoadingMore(state),
      );

      await loadingState;

      // The old request completes while the new one is still active.
      oldRequest.completer.complete(
        Right(_page([_product(11)])),
      );

      await Future<void>.delayed(Duration.zero);

      expect(_isLoadingMore(bloc.state), isTrue);
      expect(_productIds(bloc.state), [12]);
      expect(repository.pageCalls, hasLength(4));

      final finalState = _waitForState(
        bloc,
        (state) => !_isLoadingMore(state) && _productIds(state).contains(14),
      );

      newRequest.completer.complete(
        Right(
          _page(
            [_product(14)],
            hasMore: false,
          ),
        ),
      );

      await finalState;

      expect(_productIds(bloc.state), [12, 14]);
      expect(_hasMore(bloc.state), isFalse);
    });

    test('availability update invalidates pending pagination', () async {
      await _loadFirstPage(
        bloc,
        repository,
        productId: 30,
        hasMore: true,
      );

      bloc.add(const SellerProductsEvent.loadMoreRequested());

      final oldLoadMore = await _waitForPageCall(repository, 1);

      bloc.add(
        const SellerProductsEvent.availabilityChanged(
          productId: 30,
          isAvailable: false,
        ),
      );

      final mutation = await _waitForMutation(
        repository.availabilityCalls,
        0,
      );

      mutation.completer.complete(const Right(true));

      final refreshRequest = await _waitForPageCall(repository, 2);

      final refreshedState = _waitForState(
        bloc,
        (state) =>
            _productIds(state).contains(30) && _updatingIds(state).isEmpty,
      );

      refreshRequest.completer.complete(
        Right(
          _page(
            [_product(30, isAvailable: false)],
            hasMore: true,
            nextOffset: 20,
          ),
        ),
      );

      await refreshedState;

      // The old page must not restore stale data.
      oldLoadMore.completer.complete(
        Right(_page([_product(31)])),
      );

      await Future<void>.delayed(Duration.zero);

      expect(_productIds(bloc.state), [30]);
      expect(_isLoadingMore(bloc.state), isFalse);
      expect(_updatingIds(bloc.state), isEmpty);

      final product = _loadedProducts(bloc.state).single;
      expect(product.isAvailable, isFalse);
    });

    test('delete invalidates pending pagination', () async {
      await _loadFirstPage(
        bloc,
        repository,
        productId: 40,
        hasMore: true,
      );

      bloc.add(const SellerProductsEvent.loadMoreRequested());

      final oldLoadMore = await _waitForPageCall(repository, 1);

      bloc.add(
        const SellerProductsEvent.deleteRequested(productId: 40),
      );

      final deleteCall = await _waitForMutation(
        repository.deleteCalls,
        0,
      );

      deleteCall.completer.complete(const Right(true));

      final refreshRequest = await _waitForPageCall(repository, 2);

      final refreshedState = _waitForState(
        bloc,
        (state) =>
            _productIds(state).contains(42) && _updatingIds(state).isEmpty,
      );

      refreshRequest.completer.complete(
        Right(
          _page(
            [_product(42)],
            hasMore: false,
          ),
        ),
      );

      await refreshedState;

      // The page that started before deletion must be ignored.
      oldLoadMore.completer.complete(
        Right(_page([_product(41)])),
      );

      await Future<void>.delayed(Duration.zero);

      expect(_productIds(bloc.state), [42]);
      expect(_isLoadingMore(bloc.state), isFalse);
      expect(_updatingIds(bloc.state), isEmpty);
    });

    test('releases the loading lock after a Failure response', () async {
      await _loadFirstPage(
        bloc,
        repository,
        productId: 50,
        hasMore: true,
      );

      bloc.add(const SellerProductsEvent.loadMoreRequested());

      final failedCall = await _waitForPageCall(repository, 1);

      final failedState = _waitForState(
        bloc,
        (state) => !_isLoadingMore(state) && _paginationError(state) != null,
      );

      failedCall.completer.complete(
        Left(const ServerFailure('تعذر تحميل المزيد')),
      );

      await failedState;

      expect(_productIds(bloc.state), [50]);
      expect(_hasMore(bloc.state), isTrue);
      expect(_isLoadingMore(bloc.state), isFalse);

      // Retry should work after a failure.
      bloc.add(const SellerProductsEvent.loadMoreRequested());

      final retryCall = await _waitForPageCall(repository, 2);

      final retryState = _waitForState(
        bloc,
        (state) => !_isLoadingMore(state) && _productIds(state).contains(51),
      );

      retryCall.completer.complete(
        Right(_page([_product(51)])),
      );

      await retryState;

      expect(_productIds(bloc.state), [50, 51]);
    });

    test('releases the loading lock after an unexpected exception', () async {
      await _loadFirstPage(
        bloc,
        repository,
        productId: 60,
        hasMore: true,
      );

      bloc.add(const SellerProductsEvent.loadMoreRequested());

      final failedCall = await _waitForPageCall(repository, 1);

      final failedState = _waitForState(
        bloc,
        (state) => !_isLoadingMore(state) && _paginationError(state) != null,
      );

      failedCall.completer.completeError(
        StateError('Unexpected repository error'),
      );

      await failedState;

      expect(_productIds(bloc.state), [60]);
      expect(_hasMore(bloc.state), isTrue);
      expect(_isLoadingMore(bloc.state), isFalse);

      bloc.add(const SellerProductsEvent.loadMoreRequested());

      final retryCall = await _waitForPageCall(repository, 2);

      final retryState = _waitForState(
        bloc,
        (state) => !_isLoadingMore(state) && _productIds(state).contains(61),
      );

      retryCall.completer.complete(
        Right(_page([_product(61)])),
      );

      await retryState;

      expect(_productIds(bloc.state), [60, 61]);
    });

    test(
      'failed mutation preserves products and clears updating marker',
      () async {
        await _loadFirstPage(
          bloc,
          repository,
          productId: 70,
          hasMore: true,
        );

        bloc.add(
          const SellerProductsEvent.availabilityChanged(
            productId: 70,
            isAvailable: false,
          ),
        );

        final mutation = await _waitForMutation(
          repository.availabilityCalls,
          0,
        );

        final failedState = _waitForState(
          bloc,
          (state) => _updatingIds(state).isEmpty && _message(state) != null,
        );

        mutation.completer.complete(
          Left(const ServerFailure('فشل تحديث المنتج')),
        );

        await failedState;

        expect(_productIds(bloc.state), [70]);
        expect(_updatingIds(bloc.state), isEmpty);
        expect(_hasMore(bloc.state), isTrue);
      },
    );

    test(
      'preserves products when mutation succeeds but refresh fails',
      () async {
        await _loadFirstPage(
          bloc,
          repository,
          productId: 80,
          hasMore: true,
        );

        bloc.add(
          const SellerProductsEvent.availabilityChanged(
            productId: 80,
            isAvailable: false,
          ),
        );

        final mutation = await _waitForMutation(
          repository.availabilityCalls,
          0,
        );

        mutation.completer.complete(const Right(true));

        final refreshRequest = await _waitForPageCall(repository, 1);

        final preservedState = _waitForState(
          bloc,
          (state) =>
              _productIds(state).contains(80) &&
              _updatingIds(state).isEmpty &&
              _message(state) != null,
        );

        refreshRequest.completer.complete(
          Left(const ServerFailure('تعذر تحديث القائمة')),
        );

        await preservedState;

        expect(_productIds(bloc.state), [80]);
        expect(_updatingIds(bloc.state), isEmpty);
        expect(_hasMore(bloc.state), isFalse);
        expect(_message(bloc.state), contains('تم تنفيذ العملية'));
      },
    );
  });
}

class _FakeProductRepository extends ProductRepository {
  _FakeProductRepository() : super(api: _UnusedProductApi());

  final List<_PageCall> pageCalls = [];
  final List<_MutationCall> availabilityCalls = [];
  final List<_MutationCall> deleteCalls = [];

  @override
  Future<Either<Failure, ProductPage>> getMyProducts({
    int limit = 20,
    int offset = 0,
  }) {
    final call = _PageCall(limit: limit, offset: offset);
    pageCalls.add(call);
    return call.completer.future;
  }

  @override
  Future<Either<Failure, bool>> toggleProductAvailability({
    required int productId,
    required bool isAvailable,
  }) {
    final call = _MutationCall(
      productId: productId,
      isAvailable: isAvailable,
    );

    availabilityCalls.add(call);
    return call.completer.future;
  }

  @override
  Future<Either<Failure, bool>> deleteProduct(int productId) {
    final call = _MutationCall(productId: productId);
    deleteCalls.add(call);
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

class _PageCall {
  _PageCall({
    required this.limit,
    required this.offset,
  });

  final int limit;
  final int offset;

  final Completer<Either<Failure, ProductPage>> completer =
      Completer<Either<Failure, ProductPage>>();
}

class _MutationCall {
  _MutationCall({
    required this.productId,
    this.isAvailable,
  });

  final int productId;
  final bool? isAvailable;

  final Completer<Either<Failure, bool>> completer =
      Completer<Either<Failure, bool>>();
}

Future<_PageCall> _waitForPageCall(
  _FakeProductRepository repository,
  int index,
) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    if (repository.pageCalls.length > index) {
      return repository.pageCalls[index];
    }

    await Future<void>.delayed(Duration.zero);
  }

  throw StateError('Product page request $index was not started.');
}

Future<_MutationCall> _waitForMutation(
  List<_MutationCall> calls,
  int index,
) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    if (calls.length > index) {
      return calls[index];
    }

    await Future<void>.delayed(Duration.zero);
  }

  throw StateError('Product mutation $index was not started.');
}

Future<SellerProductsState> _waitForState(
  SellerProductsBloc bloc,
  bool Function(SellerProductsState state) predicate,
) {
  if (predicate(bloc.state)) {
    return Future.value(bloc.state);
  }

  return bloc.stream.firstWhere(predicate);
}

Future<void> _loadFirstPage(
  SellerProductsBloc bloc,
  _FakeProductRepository repository, {
  required int productId,
  bool hasMore = false,
}) async {
  bloc.add(const SellerProductsEvent.started());

  final call = await _waitForPageCall(repository, 0);

  final loadedState = _waitForState(
    bloc,
    (state) => _productIds(state).contains(productId),
  );

  call.completer.complete(
    Right(
      _page(
        [_product(productId)],
        hasMore: hasMore,
        nextOffset: hasMore ? 20 : null,
      ),
    ),
  );

  await loadedState;
}

Product _product(
  int id, {
  bool isAvailable = true,
}) {
  return Product(
    id: id,
    sellerId: 1,
    name: 'Product $id',
    price: 10,
    isAvailable: isAvailable,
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

List<Product> _loadedProducts(SellerProductsState state) {
  return state.maybeWhen(
    loaded:
        (
          products,
          updatingProductIds,
          message,
          hasMore,
          isLoadingMore,
          paginationError,
        ) => products,
    orElse: () => <Product>[],
  );
}

List<int?> _productIds(SellerProductsState state) {
  return _loadedProducts(state).map((product) => product.id).toList();
}

Set<int> _updatingIds(SellerProductsState state) {
  return state.maybeWhen(
    loaded:
        (
          products,
          updatingProductIds,
          message,
          hasMore,
          isLoadingMore,
          paginationError,
        ) => updatingProductIds,
    orElse: () => <int>{},
  );
}

bool _isLoadingMore(SellerProductsState state) {
  return state.maybeWhen(
    loaded:
        (
          products,
          updatingProductIds,
          message,
          hasMore,
          isLoadingMore,
          paginationError,
        ) => isLoadingMore,
    orElse: () => false,
  );
}

bool _hasMore(SellerProductsState state) {
  return state.maybeWhen(
    loaded:
        (
          products,
          updatingProductIds,
          message,
          hasMore,
          isLoadingMore,
          paginationError,
        ) => hasMore,
    orElse: () => false,
  );
}

String? _paginationError(SellerProductsState state) {
  return state.maybeWhen(
    loaded:
        (
          products,
          updatingProductIds,
          message,
          hasMore,
          isLoadingMore,
          paginationError,
        ) => paginationError,
    orElse: () => null,
  );
}

String? _message(SellerProductsState state) {
  return state.maybeWhen(
    loaded:
        (
          products,
          updatingProductIds,
          message,
          hasMore,
          isLoadingMore,
          paginationError,
        ) => message,
    orElse: () => null,
  );
}
