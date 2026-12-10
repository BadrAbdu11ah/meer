import 'package:fpdart/fpdart.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/repository/product_repository.dart';

part 'seller_products_event.dart';
part 'seller_products_state.dart';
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
    on<SellerProductAvailabilityChanged>(_onAvailabilityChanged);
    on<SellerProductDeleteRequested>(_onDeleteRequested);
    on<SellerProductsLoadMoreRequested>(_onLoadMoreRequested);
  }

  int _nextOffset = 0;
  int _listGeneration = 0;
  int _loadMoreRequestId = 0;

  bool _isLoadingMore = false;

  // المصدر الداخلي لحالة المنتجات التي يجري تعديلها.
  final Set<int> _pendingMutationIds = {};

  /// إبطال طلبات Pagination السابقة وإعادة ضبط الصفحة.
  int _invalidatePagination() {
    _listGeneration++;
    _loadMoreRequestId++;

    _nextOffset = 0;
    _isLoadingMore = false;

    return _listGeneration;
  }

  bool _isCurrentListRequest(
    int generation,
    Emitter<SellerProductsState> emit,
  ) {
    return generation == _listGeneration && !emit.isDone;
  }

  bool _ownsLoadMoreRequest(
    int generation,
    int requestId,
    Emitter<SellerProductsState> emit,
  ) {
    return generation == _listGeneration &&
        requestId == _loadMoreRequestId &&
        !emit.isDone;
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

    final generation = _invalidatePagination();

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
          _nextOffset = page.nextOffset ?? 0;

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

  /// تغيير توفر منتج يملكه البائع الحالي.
  Future<void> _onAvailabilityChanged(
    SellerProductAvailabilityChanged event,
    Emitter<SellerProductsState> emit,
  ) async {
    await _runProductMutation(
      event.productId,
      () => _productRepository.toggleProductAvailability(
        productId: event.productId,
        isAvailable: event.isAvailable,
      ),
      'تعذر تحديث حالة المنتج.',
      emit,
    );
  }

  /// حذف منتج يملكه البائع الحالي.
  Future<void> _onDeleteRequested(
    SellerProductDeleteRequested event,
    Emitter<SellerProductsState> emit,
  ) async {
    await _runProductMutation(
      event.productId,
      () => _productRepository.deleteProduct(event.productId),
      'حدث خطأ أثناء حذف المنتج.',
      emit,
      requireProductInList: true,
    );
  }

  /// تنفيذ عملية تعديل أو حذف مع حماية حالة القائمة.
  Future<void> _runProductMutation(
    int productId,
    Future<Either<Failure, bool>> Function() action,
    String unexpectedErrorMessage,
    Emitter<SellerProductsState> emit, {
    bool requireProductInList = false,
  }) async {
    final current = _currentLoadedSnapshot();

    if (current == null || emit.isDone) return;

    if (_pendingMutationIds.contains(productId)) return;

    if (requireProductInList &&
        !current.products.any((product) => product.id == productId)) {
      return;
    }

    _pendingMutationIds.add(productId);

    emit(
      SellerProductsState.loaded(
        products: current.products,
        updatingProductIds: Set<int>.from(_pendingMutationIds),
        hasMore: current.hasMore,
        isLoadingMore: current.isLoadingMore,
        paginationError: current.paginationError,
      ),
    );

    try {
      final result = await action();

      await result.fold<Future<void>>(
        (failure) async {
          _finishMutationWithFailure(
            productId,
            failure.message,
            emit,
          );
        },
        (_) async {
          await _refreshAfterMutation(
            productId,
            emit,
            fallbackSnapshot: current,
          );
        },
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      _finishMutationWithFailure(
        productId,
        unexpectedErrorMessage,
        emit,
      );
    }
  }

  /// تحديث القائمة من الصفحة الأولى بعد نجاح التعديل أو الحذف.
  Future<void> _refreshAfterMutation(
    int productId,
    Emitter<SellerProductsState> emit, {
    required _LoadedProductsSnapshot fallbackSnapshot,
  }) async {
    final previous = _currentLoadedSnapshot() ?? fallbackSnapshot;
    final generation = _invalidatePagination();

    try {
      final result = await _productRepository.getMyProducts(
        limit: 20,
        offset: 0,
      );

      if (!_isCurrentListRequest(generation, emit)) return;

      result.fold(
        (failure) {
          _pendingMutationIds.remove(productId);

          emit(
            SellerProductsState.loaded(
              products: previous.products,
              updatingProductIds: Set<int>.from(_pendingMutationIds),
              message:
                  'تم تنفيذ العملية، لكن تعذر تحديث قائمة المنتجات. أعد تحميل الصفحة.',
              hasMore: false,
            ),
          );
        },
        (page) {
          _pendingMutationIds.remove(productId);
          _nextOffset = page.nextOffset ?? 0;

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

      _pendingMutationIds.remove(productId);

      emit(
        SellerProductsState.loaded(
          products: previous.products,
          updatingProductIds: Set<int>.from(_pendingMutationIds),
          message:
              'تم تنفيذ العملية، لكن تعذر تحديث قائمة المنتجات. أعد تحميل الصفحة.',
          hasMore: false,
        ),
      );
    } finally {
      final removed = _pendingMutationIds.remove(productId);

      // إذا أُبطل هذا التحديث بسبب عملية أحدث، نزامن مؤشرات التحديث
      // مع الحالة الحالية دون التأثير في الطلب الأحدث.
      if (removed && generation != _listGeneration) {
        _syncPendingMutationIds(emit);
      }
    }
  }

  /// معالجة فشل التعديل مع الحفاظ على أحدث قائمة.
  void _finishMutationWithFailure(
    int productId,
    String message,
    Emitter<SellerProductsState> emit,
  ) {
    _pendingMutationIds.remove(productId);

    final latest = _currentLoadedSnapshot();

    if (latest == null || emit.isDone) return;

    emit(
      SellerProductsState.loaded(
        products: latest.products,
        updatingProductIds: Set<int>.from(_pendingMutationIds),
        message: message,
        hasMore: latest.hasMore,
        isLoadingMore: latest.isLoadingMore,
        paginationError: latest.paginationError,
      ),
    );
  }

  /// مزامنة مؤشرات المنتجات التي ما زالت قيد التعديل.
  void _syncPendingMutationIds(
    Emitter<SellerProductsState> emit,
  ) {
    final latest = _currentLoadedSnapshot();

    if (latest == null || emit.isDone) return;

    emit(
      SellerProductsState.loaded(
        products: latest.products,
        updatingProductIds: Set<int>.from(_pendingMutationIds),
        message: latest.message,
        hasMore: latest.hasMore,
        isLoadingMore: latest.isLoadingMore,
        paginationError: latest.paginationError,
      ),
    );
  }

  /// تحميل الصفحة التالية.
  Future<void> _onLoadMoreRequested(
    SellerProductsLoadMoreRequested event,
    Emitter<SellerProductsState> emit,
  ) async {
    final loaded = _currentLoadedSnapshot();

    if (loaded == null ||
        !loaded.hasMore ||
        loaded.isLoadingMore ||
        _isLoadingMore ||
        emit.isDone) {
      return;
    }

    final generation = _listGeneration;
    final requestId = ++_loadMoreRequestId;
    final offset = _nextOffset;

    _isLoadingMore = true;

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
        offset: offset,
      );

      if (!_ownsLoadMoreRequest(
        generation,
        requestId,
        emit,
      )) {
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

          _nextOffset = page.nextOffset ?? _nextOffset;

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

      if (!_ownsLoadMoreRequest(
        generation,
        requestId,
        emit,
      )) {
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
      // لا يسمح لطلب قديم بتحرير قفل طلب أحدث.
      if (generation == _listGeneration && requestId == _loadMoreRequestId) {
        _isLoadingMore = false;
      }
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
}
