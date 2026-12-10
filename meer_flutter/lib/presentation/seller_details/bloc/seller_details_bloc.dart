import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/repository/product_repository.dart';
import 'package:meer_flutter/repository/seller_repository.dart';

part 'seller_details_event.dart';
part 'seller_details_state.dart';
part 'seller_details_bloc.freezed.dart';

class SellerDetailsBloc extends Bloc<SellerDetailsEvent, SellerDetailsState> {
  SellerDetailsBloc(
    this._sellerRepository,
    this._productRepository,
  ) : super(const SellerDetailsState.initial()) {
    on<SellerDetailsLoadRequested>(_onLoadRequested);
    on<SellerDetailsLoadMoreRequested>(_onLoadMoreRequested);
  }

  int _nextOffset = 0;
  int _sellerGeneration = 0;
  int _loadMoreRequestId = 0;

  bool _isLoadingMore = false;
  int? _sellerId;

  final SellerRepository _sellerRepository;
  final ProductRepository _productRepository;

  bool _isCurrentRequest(
    int generation,
    Emitter<SellerDetailsState> emit,
  ) {
    return generation == _sellerGeneration && !emit.isDone;
  }

  bool _ownsLoadMoreRequest(
    int generation,
    int requestId,
    Emitter<SellerDetailsState> emit,
  ) {
    return generation == _sellerGeneration &&
        requestId == _loadMoreRequestId &&
        !emit.isDone;
  }

  Future<void> _onLoadRequested(
    SellerDetailsLoadRequested event,
    Emitter<SellerDetailsState> emit,
  ) async {
    // Invalidate all operations belonging to the previous seller.
    final generation = ++_sellerGeneration;
    _loadMoreRequestId++;

    _nextOffset = 0;
    _isLoadingMore = false;
    _sellerId = event.sellerId;

    emit(const SellerDetailsState.loading());

    try {
      final sellerResult = await _sellerRepository.getPublicSellerInfo(
        sellerId: event.sellerId,
      );

      if (!_isCurrentRequest(generation, emit)) return;

      SellerPublicInfo? seller;
      String? errorMessage;

      sellerResult.fold(
        (failure) {
          errorMessage = failure.message;
        },
        (value) {
          seller = value;
        },
      );

      if (seller == null) {
        emit(
          SellerDetailsState.error(
            errorMessage ?? 'تعذر تحميل معلومات الأسرة المنتجة.',
          ),
        );
        return;
      }

      final productsResult = await _productRepository.getProductsBySeller(
        event.sellerId,
        limit: 20,
        offset: 0,
      );

      if (!_isCurrentRequest(generation, emit)) return;

      ProductPage? products;

      productsResult.fold(
        (failure) {
          errorMessage = failure.message;
        },
        (value) {
          products = value;
        },
      );

      if (products == null) {
        emit(
          SellerDetailsState.error(
            errorMessage ?? 'تعذر تحميل منتجات الأسرة المنتجة.',
          ),
        );
        return;
      }

      final page = products!;
      _nextOffset = page.nextOffset ?? 0;

      emit(
        SellerDetailsState.loaded(
          seller: seller!,
          products: _uniqueProducts(page.items),
          hasMore: page.hasMore,
        ),
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      if (!_isCurrentRequest(generation, emit)) return;

      emit(
        const SellerDetailsState.error(
          'حدث خطأ أثناء تحميل صفحة الأسرة المنتجة.',
        ),
      );
    }
  }

  Future<void> _onLoadMoreRequested(
    SellerDetailsLoadMoreRequested event,
    Emitter<SellerDetailsState> emit,
  ) async {
    final loaded = state.maybeWhen(
      loaded: (seller, products, hasMore, isLoadingMore, error) =>
          hasMore && !isLoadingMore ? (seller, products) : null,
      orElse: () => null,
    );

    final sellerId = _sellerId;

    if (loaded == null || sellerId == null || _isLoadingMore) {
      return;
    }

    final generation = _sellerGeneration;
    final requestId = ++_loadMoreRequestId;
    final offset = _nextOffset;

    _isLoadingMore = true;

    emit(
      SellerDetailsState.loaded(
        seller: loaded.$1,
        products: loaded.$2,
        hasMore: true,
        isLoadingMore: true,
      ),
    );

    try {
      final result = await _productRepository.getProductsBySeller(
        sellerId,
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
          emit(
            SellerDetailsState.loaded(
              seller: loaded.$1,
              products: loaded.$2,
              hasMore: true,
              isLoadingMore: false,
              error: failure.message,
            ),
          );
        },
        (page) {
          _nextOffset = page.nextOffset ?? _nextOffset;

          emit(
            SellerDetailsState.loaded(
              seller: loaded.$1,
              products: _uniqueProducts([
                ...loaded.$2,
                ...page.items,
              ]),
              hasMore: page.hasMore,
              isLoadingMore: false,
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
        SellerDetailsState.loaded(
          seller: loaded.$1,
          products: loaded.$2,
          hasMore: true,
          isLoadingMore: false,
          error: 'تعذر تحميل المزيد من منتجات الأسرة المنتجة.',
        ),
      );
    } finally {
      // Only the request that owns the lock may release it.
      if (requestId == _loadMoreRequestId) {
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
