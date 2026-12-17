part of 'seller_products_bloc.dart';

extension SellerProductsMutations on SellerProductsBloc {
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
      _reportUnexpectedError(error, stackTrace);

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
    final generation = _paginationCoordinator.invalidate();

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
      _reportUnexpectedError(error, stackTrace);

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
      if (removed && !_paginationCoordinator.isCurrentListRequest(generation)) {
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
}
