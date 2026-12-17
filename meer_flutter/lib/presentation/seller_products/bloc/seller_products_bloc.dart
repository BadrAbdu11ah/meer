import 'package:fpdart/fpdart.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/presentation/seller_products/logic/seller_products_pagination_coordinator.dart';
import 'package:meer_flutter/repository/product_repository.dart';

part 'seller_products_event.dart';
part 'seller_products_state.dart';
part 'seller_products_mutations.dart';
part 'seller_products_bloc.freezed.dart';

typedef _LoadedProductsSnapshot = ({
  List<Product> products,
  Set<int> updatingProductIds,
  String? message,
  bool hasMore,
  bool isLoadingMore,
  String? paginationError,
});

class SellerProductsBloc
    extends Bloc<SellerProductsEvent, SellerProductsState> {
  final ProductRepository _productRepository;

  SellerProductsBloc(this._productRepository)
    : super(const SellerProductsState.initial()) {
    on<SellerProductsStarted>(_onStarted);
    on<SellerProductsRefreshRequested>(_onRefreshRequested);
    on<SellerProductAvailabilityChanged>(
      (event, emit) => _onAvailabilityChanged(event, emit),
    );

    on<SellerProductDeleteRequested>(
      (event, emit) => _onDeleteRequested(event, emit),
    );
    on<SellerProductsLoadMoreRequested>(_onLoadMoreRequested);
  }

  final SellerProductsPaginationCoordinator _paginationCoordinator =
      SellerProductsPaginationCoordinator();

  // المصدر الداخلي لحالة المنتجات التي يجري تعديلها.
  final Set<int> _pendingMutationIds = {};

  bool _isCurrentListRequest(
    int generation,
    Emitter<SellerProductsState> emit,
  ) {
    return _paginationCoordinator.isCurrentListRequest(generation) &&
        !emit.isDone;
  }

  bool _ownsLoadMoreRequest(
    SellerProductsPageRequest request,
    Emitter<SellerProductsState> emit,
  ) {
    return _paginationCoordinator.ownsLoadMoreRequest(request) && !emit.isDone;
  }

  _LoadedProductsSnapshot? _currentLoadedSnapshot() {
    return state.maybeWhen(
      loaded:
          (
            products,
            updatingProductIds,
            message,
            hasMore,
            isLoadingMore,
            paginationError,
          ) => (
            products: products,
            updatingProductIds: Set<int>.from(updatingProductIds),
            message: message,
            hasMore: hasMore,
            isLoadingMore: isLoadingMore,
            paginationError: paginationError,
          ),
      orElse: () => null,
    );
  }

  /// تحميل منتجات البائع الحالي.
  Future<void> _onStarted(
    SellerProductsStarted event,
    Emitter<SellerProductsState> emit,
  ) async {
    await _loadProducts(emit);
  }

  /// إعادة تحميل قائمة المنتجات.
  Future<void> _onRefreshRequested(
    SellerProductsRefreshRequested event,
    Emitter<SellerProductsState> emit,
  ) async {
    await _loadProducts(emit);
  }

  Future<void> _loadProducts(
    Emitter<SellerProductsState> emit,
  ) async {
    if (emit.isDone) return;

    final generation = _paginationCoordinator.invalidate();

    emit(const SellerProductsState.loading());

    try {
      final result = await _productRepository.getMyProducts(
        limit: 20,
        offset: 0,
      );

      if (!_isCurrentListRequest(generation, emit)) return;

      result.fold(
        (failure) {
          emit(SellerProductsState.error(failure.message));
        },
        (page) {
          _paginationCoordinator.updateNextOffset(
            page.nextOffset ?? 0,
          );

          emit(
            SellerProductsState.loaded(
              products: _uniqueProducts(page.items),
              updatingProductIds: Set<int>.from(_pendingMutationIds),
              hasMore: page.hasMore,
            ),
          );
        },
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      if (!_isCurrentListRequest(generation, emit)) return;

      emit(
        const SellerProductsState.error(
          'حدث خطأ أثناء تحميل منتجات متجرك.',
        ),
      );
    }
  }

  /// تحميل الصفحة التالية.
  Future<void> _onLoadMoreRequested(
    SellerProductsLoadMoreRequested event,
    Emitter<SellerProductsState> emit,
  ) async {
    final loaded = _currentLoadedSnapshot();

    if (loaded == null || emit.isDone) return;

    final request = _paginationCoordinator.beginLoadMore(
      hasMore: loaded.hasMore,
      stateIsLoadingMore: loaded.isLoadingMore,
    );

    if (request == null) return;

    emit(
      SellerProductsState.loaded(
        products: loaded.products,
        updatingProductIds: loaded.updatingProductIds,
        message: loaded.message,
        hasMore: loaded.hasMore,
        isLoadingMore: true,
        paginationError: null,
      ),
    );

    try {
      final result = await _productRepository.getMyProducts(
        limit: 20,
        offset: request.offset,
      );

      if (!_ownsLoadMoreRequest(request, emit)) {
        return;
      }

      result.fold(
        (failure) {
          final latest = _currentLoadedSnapshot();

          if (latest == null || emit.isDone) return;

          emit(
            SellerProductsState.loaded(
              products: latest.products,
              updatingProductIds: latest.updatingProductIds,
              message: latest.message,
              hasMore: latest.hasMore,
              isLoadingMore: false,
              paginationError: failure.message,
            ),
          );
        },
        (page) {
          final latest = _currentLoadedSnapshot();

          if (latest == null || emit.isDone) return;

          _paginationCoordinator.updateNextOffset(
            page.nextOffset ?? _paginationCoordinator.nextOffset,
          );

          emit(
            SellerProductsState.loaded(
              products: _uniqueProducts([
                ...latest.products,
                ...page.items,
              ]),
              updatingProductIds: latest.updatingProductIds,
              message: latest.message,
              hasMore: page.hasMore,
              isLoadingMore: false,
              paginationError: null,
            ),
          );
        },
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      if (!_ownsLoadMoreRequest(request, emit)) {
        return;
      }

      final latest = _currentLoadedSnapshot();

      if (latest == null) return;

      emit(
        SellerProductsState.loaded(
          products: latest.products,
          updatingProductIds: latest.updatingProductIds,
          message: latest.message,
          hasMore: latest.hasMore,
          isLoadingMore: false,
          paginationError: 'تعذر تحميل المزيد من المنتجات.',
        ),
      );
    } finally {
      _paginationCoordinator.completeLoadMore(request);
    }
  }

  List<Product> _uniqueProducts(Iterable<Product> products) {
    final byId = <int, Product>{};

    for (final product in products) {
      final id = product.id;

      if (id != null) {
        byId.putIfAbsent(id, () => product);
      }
    }

    return byId.values.toList();
  }

  void _reportUnexpectedError(
    Object error,
    StackTrace stackTrace,
  ) {
    addError(error, stackTrace);
  }
}
