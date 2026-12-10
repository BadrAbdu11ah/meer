import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/repository/search_repository.dart';

part 'search_event.dart';
part 'search_state.dart';
part 'search_bloc.freezed.dart';

class SearchBloc extends Bloc<SearchEvent, SearchState> {
  final SearchRepository searchRepository;

  SearchBloc(this.searchRepository) : super(const SearchState()) {
    on<QueryChanged>(_onQueryChanged);
    on<ClearSearch>(_onClearSearch);
    on<SearchLoadMoreRequested>(_onLoadMoreRequested);
  }

  int _nextOffset = 0;
  int _queryGeneration = 0;

  // Identifies the load-more request that currently owns the lock.
  int _loadMoreRequestId = 0;

  bool _isLoadingMore = false;
  String _currentQuery = '';

  void _invalidatePagination() {
    _queryGeneration++;
    _loadMoreRequestId++;
    _nextOffset = 0;
    _isLoadingMore = false;
  }

  bool _isCurrentQuery(
    int generation,
    Emitter<SearchState> emit,
  ) {
    return generation == _queryGeneration && !emit.isDone;
  }

  bool _ownsLoadMoreRequest(
    int generation,
    int requestId,
    Emitter<SearchState> emit,
  ) {
    return generation == _queryGeneration &&
        requestId == _loadMoreRequestId &&
        !emit.isDone;
  }

  Future<void> _onQueryChanged(
    QueryChanged event,
    Emitter<SearchState> emit,
  ) async {
    final query = event.query.trim();

    _invalidatePagination();

    if (query.isEmpty) {
      _currentQuery = '';

      emit(
        state.copyWith(
          status: const SearchStatus.initial(),
          searchResults: [],
          hasMore: false,
          isLoadingMore: false,
          error: null,
        ),
      );

      return;
    }

    final generation = _queryGeneration;
    _currentQuery = query;

    emit(
      state.copyWith(
        status: const SearchStatus.loading(),
        searchResults: [],
        hasMore: false,
        isLoadingMore: false,
        error: null,
      ),
    );

    try {
      final response = await searchRepository.searchResults(
        query,
        limit: 20,
        offset: 0,
      );

      if (!_isCurrentQuery(generation, emit)) return;

      response.fold(
        (failure) {
          emit(
            state.copyWith(
              status: SearchStatus.failure(failure.message),
              searchResults: [],
              hasMore: false,
              isLoadingMore: false,
              error: null,
            ),
          );
        },
        (data) {
          if (data.items.isEmpty) {
            emit(
              state.copyWith(
                status: const SearchStatus.notFound(),
                searchResults: [],
                hasMore: false,
                isLoadingMore: false,
                error: null,
              ),
            );
          } else {
            _nextOffset = data.nextOffset ?? 0;

            emit(
              state.copyWith(
                status: const SearchStatus.loaded(),
                searchResults: _uniqueProducts(data.items),
                hasMore: data.hasMore,
                isLoadingMore: false,
                error: null,
              ),
            );
          }
        },
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      if (!_isCurrentQuery(generation, emit)) return;

      emit(
        state.copyWith(
          status: const SearchStatus.failure(
            'تعذر البحث عن المنتجات.',
          ),
          searchResults: [],
          hasMore: false,
          isLoadingMore: false,
          error: null,
        ),
      );
    }
  }

  void _onClearSearch(
    ClearSearch event,
    Emitter<SearchState> emit,
  ) {
    _invalidatePagination();
    _currentQuery = '';

    emit(
      state.copyWith(
        status: const SearchStatus.initial(),
        searchResults: [],
        hasMore: false,
        isLoadingMore: false,
        error: null,
      ),
    );
  }

  Future<void> _onLoadMoreRequested(
    SearchLoadMoreRequested event,
    Emitter<SearchState> emit,
  ) async {
    if (_isLoadingMore ||
        !state.hasMore ||
        state.isLoadingMore ||
        _currentQuery.isEmpty ||
        emit.isDone) {
      return;
    }

    final generation = _queryGeneration;
    final requestId = ++_loadMoreRequestId;

    final query = _currentQuery;
    final offset = _nextOffset;

    final existing = List<ProductPresentation>.from(
      state.searchResults,
    );

    _isLoadingMore = true;

    emit(
      state.copyWith(
        isLoadingMore: true,
        error: null,
      ),
    );

    try {
      final response = await searchRepository.searchResults(
        query,
        limit: 20,
        offset: offset,
      );

      if (!_ownsLoadMoreRequest(
        generation,
        requestId,
        emit,
      )) {
        return;
      }

      response.fold(
        (failure) {
          emit(
            state.copyWith(
              isLoadingMore: false,
              error: failure.message,
            ),
          );
        },
        (page) {
          _nextOffset = page.nextOffset ?? _nextOffset;

          emit(
            state.copyWith(
              searchResults: _uniqueProducts([
                ...existing,
                ...page.items,
              ]),
              hasMore: page.hasMore,
              isLoadingMore: false,
              error: null,
            ),
          );
        },
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      if (!_ownsLoadMoreRequest(
        generation,
        requestId,
        emit,
      )) {
        return;
      }

      emit(
        state.copyWith(
          isLoadingMore: false,
          error: 'تعذر تحميل المزيد من النتائج.',
        ),
      );
    } finally {
      // An old request must never release a newer request's lock.
      if (requestId == _loadMoreRequestId) {
        _isLoadingMore = false;
      }
    }
  }

  List<ProductPresentation> _uniqueProducts(
    Iterable<ProductPresentation> presentations,
  ) {
    final byId = <int, ProductPresentation>{};

    for (final presentation in presentations) {
      final id = presentation.product.id;

      if (id != null) {
        byId.putIfAbsent(id, () => presentation);
      }
    }

    return byId.values.toList();
  }
}
