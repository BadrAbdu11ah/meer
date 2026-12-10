import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/presentation/search/bloc/search_bloc.dart';
import 'package:meer_flutter/repository/local/city_local_repository.dart';
import 'package:meer_flutter/repository/search_repository.dart';

void main() {
  group('SearchBloc pagination concurrency', () {
    late _FakeSearchRepository repository;
    late SearchBloc bloc;

    setUp(() {
      repository = _FakeSearchRepository();
      bloc = SearchBloc(repository);
    });

    tearDown(() async {
      await bloc.close();
    });

    test('ignores results from an older query', () async {
      bloc.add(const SearchEvent.queryChanged('bread'));

      final oldRequest = await _waitForCall(repository, 0);

      bloc.add(const SearchEvent.queryChanged('cake'));

      final currentRequest = await _waitForCall(repository, 1);

      final loadedState = _waitForState(
        bloc,
        (state) =>
            state.status == const SearchStatus.loaded() &&
            _productIds(state).contains(2),
      );

      currentRequest.completer.complete(
        Right(
          _page([
            _presentation(2),
          ]),
        ),
      );

      await loadedState;

      // The older request finishes after the newer request.
      oldRequest.completer.complete(
        Right(
          _page([
            _presentation(1),
          ]),
        ),
      );

      await Future<void>.delayed(Duration.zero);

      expect(_productIds(bloc.state), [2]);
      expect(bloc.state.status, const SearchStatus.loaded());
    });

    test('a stale load-more request cannot overwrite a newer query', () async {
      bloc.add(const SearchEvent.queryChanged('bread'));

      final firstPage = await _waitForCall(repository, 0);

      final firstLoadedState = _waitForState(
        bloc,
        (state) =>
            state.status == const SearchStatus.loaded() &&
            _productIds(state).contains(10),
      );

      firstPage.completer.complete(
        Right(
          _page(
            [_presentation(10)],
            hasMore: true,
            nextOffset: 20,
          ),
        ),
      );

      await firstLoadedState;

      // Start loading the second page of the old query.
      bloc.add(const SearchEvent.loadMoreRequested());

      final oldLoadMore = await _waitForCall(repository, 1);

      // Change the query while the old page is still loading.
      bloc.add(const SearchEvent.queryChanged('cake'));

      final newFirstPage = await _waitForCall(repository, 2);

      final newLoadedState = _waitForState(
        bloc,
        (state) =>
            state.status == const SearchStatus.loaded() &&
            _productIds(state).contains(20),
      );

      newFirstPage.completer.complete(
        Right(
          _page(
            [_presentation(20)],
            hasMore: true,
            nextOffset: 20,
          ),
        ),
      );

      await newLoadedState;

      // Start loading the second page of the new query.
      bloc.add(const SearchEvent.loadMoreRequested());

      final newLoadMore = await _waitForCall(repository, 3);

      final loadingState = _waitForState(
        bloc,
        (state) => state.isLoadingMore,
      );

      await loadingState;

      // The old request finishes while the new request is still active.
      oldLoadMore.completer.complete(
        Right(
          _page([
            _presentation(11),
          ]),
        ),
      );

      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.isLoadingMore, isTrue);
      expect(_productIds(bloc.state), [20]);

      // A duplicate event must not start another request.
      bloc.add(const SearchEvent.loadMoreRequested());

      await Future<void>.delayed(Duration.zero);

      expect(repository.calls, hasLength(4));

      final finalLoadedState = _waitForState(
        bloc,
        (state) => !state.isLoadingMore && _productIds(state).contains(22),
      );

      newLoadMore.completer.complete(
        Right(
          _page(
            [_presentation(22)],
            hasMore: false,
          ),
        ),
      );

      await finalLoadedState;

      expect(_productIds(bloc.state), [20, 22]);
      expect(bloc.state.hasMore, isFalse);
    });

    test('releases the loading lock after a Failure response', () async {
      bloc.add(const SearchEvent.queryChanged('bread'));

      final firstPage = await _waitForCall(repository, 0);

      final firstLoadedState = _waitForState(
        bloc,
        (state) => state.status == const SearchStatus.loaded(),
      );

      firstPage.completer.complete(
        Right(
          _page(
            [_presentation(30)],
            hasMore: true,
            nextOffset: 20,
          ),
        ),
      );

      await firstLoadedState;

      bloc.add(const SearchEvent.loadMoreRequested());

      final failedRequest = await _waitForCall(repository, 1);

      final failedState = _waitForState(
        bloc,
        (state) => !state.isLoadingMore && state.error != null,
      );

      failedRequest.completer.complete(
        Left(
          const ServerFailure('تعذر تحميل النتائج'),
        ),
      );

      await failedState;

      expect(bloc.state.hasMore, isTrue);
      expect(bloc.state.isLoadingMore, isFalse);
      expect(_productIds(bloc.state), [30]);

      // A new request should be possible after the failure.
      bloc.add(const SearchEvent.loadMoreRequested());

      final retryRequest = await _waitForCall(repository, 2);

      final retryLoadedState = _waitForState(
        bloc,
        (state) => !state.isLoadingMore && _productIds(state).contains(31),
      );

      retryRequest.completer.complete(
        Right(
          _page(
            [_presentation(31)],
            hasMore: false,
          ),
        ),
      );

      await retryLoadedState;

      expect(_productIds(bloc.state), [30, 31]);
      expect(bloc.state.error, isNull);
    });

    test('releases the loading lock after an unexpected exception', () async {
      bloc.add(const SearchEvent.queryChanged('bread'));

      final firstPage = await _waitForCall(repository, 0);

      final firstLoadedState = _waitForState(
        bloc,
        (state) => state.status == const SearchStatus.loaded(),
      );

      firstPage.completer.complete(
        Right(
          _page(
            [_presentation(40)],
            hasMore: true,
            nextOffset: 20,
          ),
        ),
      );

      await firstLoadedState;

      bloc.add(const SearchEvent.loadMoreRequested());

      final failedRequest = await _waitForCall(repository, 1);

      final failedState = _waitForState(
        bloc,
        (state) => !state.isLoadingMore && state.error != null,
      );

      failedRequest.completer.completeError(
        StateError('Unexpected repository error'),
      );

      await failedState;

      expect(bloc.state.isLoadingMore, isFalse);
      expect(bloc.state.hasMore, isTrue);
      expect(_productIds(bloc.state), [40]);

      // Verify that the loading lock was released.
      bloc.add(const SearchEvent.loadMoreRequested());

      final retryRequest = await _waitForCall(repository, 2);

      final retryLoadedState = _waitForState(
        bloc,
        (state) => !state.isLoadingMore && _productIds(state).contains(41),
      );

      retryRequest.completer.complete(
        Right(
          _page(
            [_presentation(41)],
            hasMore: false,
          ),
        ),
      );

      await retryLoadedState;

      expect(_productIds(bloc.state), [40, 41]);
    });

    test('clear search invalidates an active load-more request', () async {
      bloc.add(const SearchEvent.queryChanged('bread'));

      final firstPage = await _waitForCall(repository, 0);

      final firstLoadedState = _waitForState(
        bloc,
        (state) => state.status == const SearchStatus.loaded(),
      );

      firstPage.completer.complete(
        Right(
          _page(
            [_presentation(50)],
            hasMore: true,
            nextOffset: 20,
          ),
        ),
      );

      await firstLoadedState;

      bloc.add(const SearchEvent.loadMoreRequested());

      final oldLoadMore = await _waitForCall(repository, 1);

      final clearedState = _waitForState(
        bloc,
        (state) =>
            state.status == const SearchStatus.initial() &&
            state.searchResults.isEmpty &&
            !state.hasMore &&
            !state.isLoadingMore,
      );

      bloc.add(const SearchEvent.clearSearch());

      await clearedState;

      // The old request completes after the search has been cleared.
      oldLoadMore.completer.complete(
        Right(
          _page([
            _presentation(51),
          ]),
        ),
      );

      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.status, const SearchStatus.initial());
      expect(bloc.state.searchResults, isEmpty);
      expect(bloc.state.hasMore, isFalse);
      expect(bloc.state.isLoadingMore, isFalse);
    });
  });
}

class _FakeSearchRepository extends SearchRepository {
  _FakeSearchRepository()
    : super(
        CityLocalRepository(),
        api: _UnusedSearchApi(),
      );

  final List<_SearchCall> calls = [];

  @override
  Future<Either<Failure, ProductPresentationPage>> searchResults(
    String search, {
    int limit = 20,
    int offset = 0,
  }) {
    final call = _SearchCall(
      query: search,
      limit: limit,
      offset: offset,
    );

    calls.add(call);

    return call.completer.future;
  }
}

class _UnusedSearchApi implements SearchApi {
  @override
  Future<ProductPresentationPage> searchProducts(
    String search,
    MeerCity city, {
    required int limit,
    required int offset,
  }) {
    throw UnimplementedError('This API is not used by the fake repository.');
  }
}

class _SearchCall {
  _SearchCall({
    required this.query,
    required this.limit,
    required this.offset,
  });

  final String query;
  final int limit;
  final int offset;

  final Completer<Either<Failure, ProductPresentationPage>> completer =
      Completer<Either<Failure, ProductPresentationPage>>();
}

Future<_SearchCall> _waitForCall(
  _FakeSearchRepository repository,
  int index,
) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    if (repository.calls.length > index) {
      return repository.calls[index];
    }

    await Future<void>.delayed(Duration.zero);
  }

  throw StateError('Search request $index was not started.');
}

Future<SearchState> _waitForState(
  SearchBloc bloc,
  bool Function(SearchState state) predicate,
) {
  if (predicate(bloc.state)) {
    return Future.value(bloc.state);
  }

  return bloc.stream.firstWhere(predicate);
}

ProductPresentationPage _page(
  List<ProductPresentation> items, {
  bool hasMore = false,
  int? nextOffset,
}) {
  return ProductPresentationPage(
    items: items,
    hasMore: hasMore,
    nextOffset: nextOffset,
  );
}

ProductPresentation _presentation(int id) {
  return ProductPresentation(
    product: Product(
      id: id,
      sellerId: 1,
      name: 'Test product $id',
      price: 10,
      isAvailable: true,
      createdAt: DateTime.utc(2026, 1, 1),
    ),
    sellerName: 'Test seller',
  );
}

List<int?> _productIds(SearchState state) {
  return state.searchResults
      .map((presentation) => presentation.product.id)
      .toList();
}
