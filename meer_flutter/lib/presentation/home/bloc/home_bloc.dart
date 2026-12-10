import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';
import 'package:meer_flutter/core/services/location_service.dart';
import 'package:meer_flutter/repository/local/city_local_repository.dart';
import 'package:meer_flutter/repository/product_repository.dart';
import 'package:meer_flutter/repository/seller_repository.dart';

part 'home_state.dart';
part 'home_event.dart';
part 'home_bloc.freezed.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final ProductRepository _productRepository;
  final CityLocalRepository _cityRepository;
  final SellerRepository _sellerRepository;
  final LocationService _locationService;
  final CurrentUserProfileStore _currentUserProfileStore;

  HomeBloc(
    this._productRepository,
    this._cityRepository,
    this._locationService,
    this._sellerRepository,
    this._currentUserProfileStore,
  ) : super(const HomeState.initial()) {
    on<HomeStarted>(_onStarted);
    on<HomeProductsRequested>(_onProductsRequested);
    on<HomeCityChanged>(_onCityChanged);
    on<HomeLoadMoreRequested>(_onLoadMoreRequested);
  }

  int _nextOffset = 0;
  int _filterGeneration = 0;
  bool _isLoadingMore = false;

  int? get currentProfileId => _currentUserProfileStore.profileId;

  /// المدينة المختارة حاليًا.
  MeerCity get city => _cityRepository.current;

  /// هل ما زال الطلب تابعًا للجيل الحالي؟
  bool _isCurrentRequest(
    int generation,
    Emitter<HomeState> emit,
  ) {
    return generation == _filterGeneration && !emit.isDone;
  }

  /// إبطال الطلبات السابقة وإعادة ضبط Pagination.
  int _invalidatePagination() {
    _filterGeneration++;
    _nextOffset = 0;
    _isLoadingMore = false;

    return _filterGeneration;
  }

  /// أول فتح للصفحة.
  Future<void> _onStarted(
    HomeStarted event,
    Emitter<HomeState> emit,
  ) async {
    final generation = _invalidatePagination();

    emit(const HomeState.loading());

    try {
      final hasSavedCity = await _cityRepository.load();

      if (!_isCurrentRequest(generation, emit)) return;

      if (!hasSavedCity) {
        final detected = await _locationService.detectCity();

        if (!_isCurrentRequest(generation, emit)) return;

        if (detected != null) {
          await _cityRepository.save(detected);

          if (!_isCurrentRequest(generation, emit)) return;
        }
      }

      await _currentUserProfileStore.getOrLoadProfile();

      if (!_isCurrentRequest(generation, emit)) return;

      // التقاط المدينة مرة واحدة لاستخدامها في كامل الطلب.
      final selectedCity = _cityRepository.current;

      await _loadProducts(
        emit,
        generation: generation,
        city: selectedCity,
      );
    } catch (error, stackTrace) {
      if (!_isCurrentRequest(generation, emit)) return;

      addError(error, stackTrace);

      emit(
        const HomeState.error(
          'حدث خطأ غير متوقع أثناء تحميل المنتجات.',
        ),
      );
    }
  }

  /// تغيير المدينة يدويًا.
  Future<void> _onCityChanged(
    HomeCityChanged event,
    Emitter<HomeState> emit,
  ) async {
    final generation = _invalidatePagination();
    final selectedCity = event.city;

    emit(const HomeState.loading());

    try {
      await _cityRepository.save(selectedCity);

      if (!_isCurrentRequest(generation, emit)) return;

      await _loadProducts(
        emit,
        generation: generation,
        city: selectedCity,
      );
    } catch (error, stackTrace) {
      if (!_isCurrentRequest(generation, emit)) return;

      addError(error, stackTrace);

      emit(
        const HomeState.error(
          'حدث خطأ غير متوقع أثناء تحميل المنتجات.',
        ),
      );
    }
  }

  /// إعادة تحميل الصفحة الأولى، مثل السحب للتحديث.
  Future<void> _onProductsRequested(
    HomeProductsRequested event,
    Emitter<HomeState> emit,
  ) async {
    final generation = _invalidatePagination();
    final selectedCity = _cityRepository.current;

    emit(const HomeState.loading());

    await _loadProducts(
      emit,
      generation: generation,
      city: selectedCity,
    );
  }

  /// التحقق من وجود بائعين، ثم تحميل أول صفحة من المنتجات.
  Future<void> _loadProducts(
    Emitter<HomeState> emit, {
    required int generation,
    required MeerCity city,
  }) async {
    if (!_isCurrentRequest(generation, emit)) return;

    try {
      final sellerResult = await _sellerRepository.hasSellersInCity(
        city: city,
      );

      // لا تستخدم نتيجة التحقق إذا تغيرت المدينة.
      if (!_isCurrentRequest(generation, emit)) return;

      await sellerResult.fold<Future<void>>(
        (failure) async {
          if (!_isCurrentRequest(generation, emit)) return;

          emit(HomeState.error(failure.message));
        },
        (hasSellers) async {
          if (!_isCurrentRequest(generation, emit)) return;

          if (!hasSellers) {
            emit(const HomeState.noSellers());
            return;
          }

          final result = await _productRepository.getAllAvailableProducts(
            city,
            limit: 20,
            offset: 0,
          );

          // لا تستخدم نتائج المنتجات من طلب قديم.
          if (!_isCurrentRequest(generation, emit)) return;

          result.fold(
            (failure) {
              emit(HomeState.error(failure.message));
            },
            (page) {
              _nextOffset = page.nextOffset ?? 0;

              emit(
                HomeState.productsLoaded(
                  products: _uniquePresentations(page.items),
                  hasMore: page.hasMore,
                ),
              );
            },
          );
        },
      );
    } catch (error, stackTrace) {
      if (!_isCurrentRequest(generation, emit)) return;

      addError(error, stackTrace);

      emit(
        const HomeState.error(
          'حدث خطأ غير متوقع أثناء تحميل المنتجات.',
        ),
      );
    }
  }

  /// تحميل الصفحة التالية.
  Future<void> _onLoadMoreRequested(
    HomeLoadMoreRequested event,
    Emitter<HomeState> emit,
  ) async {
    if (_isLoadingMore) return;

    final currentProducts = state.maybeWhen(
      productsLoaded: (products, hasMore, isLoadingMore, error) {
        return hasMore && !isLoadingMore ? products : null;
      },
      orElse: () => null,
    );

    if (currentProducts == null) return;

    // التقاط بيانات الطلب قبل أي await.
    final generation = _filterGeneration;
    final requestedOffset = _nextOffset;
    final selectedCity = _cityRepository.current;

    _isLoadingMore = true;

    emit(
      HomeState.productsLoaded(
        products: currentProducts,
        hasMore: true,
        isLoadingMore: true,
        error: null,
      ),
    );

    try {
      final result = await _productRepository.getAllAvailableProducts(
        selectedCity,
        limit: 20,
        offset: requestedOffset,
      );

      if (!_isCurrentRequest(generation, emit)) return;

      result.fold(
        (failure) {
          emit(
            HomeState.productsLoaded(
              products: currentProducts,
              hasMore: true,
              isLoadingMore: false,
              error: failure.message,
            ),
          );
        },
        (page) {
          _nextOffset = page.nextOffset ?? requestedOffset;

          emit(
            HomeState.productsLoaded(
              products: _uniquePresentations([
                ...currentProducts,
                ...page.items,
              ]),
              hasMore: page.hasMore,
              isLoadingMore: false,
            ),
          );
        },
      );
    } catch (error, stackTrace) {
      if (!_isCurrentRequest(generation, emit)) return;

      addError(error, stackTrace);

      emit(
        HomeState.productsLoaded(
          products: currentProducts,
          hasMore: true,
          isLoadingMore: false,
          error: 'تعذر تحميل المزيد من المنتجات.',
        ),
      );
    } finally {
      // الطلب القديم لا يملك حق تحرير قفل طلب أحدث.
      if (generation == _filterGeneration) {
        _isLoadingMore = false;
      }
    }
  }

  List<ProductPresentation> _uniquePresentations(
    Iterable<ProductPresentation> presentations,
  ) {
    final byId = <int, ProductPresentation>{};

    for (final presentation in presentations) {
      final id = presentation.product.id;

      if (id == null) continue;

      byId.putIfAbsent(id, () => presentation);
    }

    return byId.values.toList();
  }
}
