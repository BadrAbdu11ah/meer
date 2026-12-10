import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';
import 'package:meer_flutter/core/services/location_service.dart';
import 'package:meer_flutter/presentation/home/bloc/home_bloc.dart';
import 'package:meer_flutter/repository/local/city_local_repository.dart';
import 'package:meer_flutter/repository/product_repository.dart';
import 'package:meer_flutter/repository/seller_repository.dart';

void main() {
  const city = MeerCity.madinah;

  group('HomeBloc pagination concurrency', () {
    test('ignores an old seller-check result after a new request', () async {
      final oldSellerResult = Completer<Either<Failure, bool>>();
      final oldSellerStarted = Completer<void>();

      var sellerCalls = 0;

      final sellerRepository = _FakeSellerRepository((_) {
        sellerCalls++;

        if (sellerCalls == 1) {
          oldSellerStarted.complete();
          return oldSellerResult.future;
        }

        return Future.value(Right<Failure, bool>(true));
      });

      final productRepository = _FakeProductRepository(
        (_, {required limit, required offset}) async {
          return Right(_page([2]));
        },
      );

      final harness = _createHarness(
        sellerRepository: sellerRepository,
        productRepository: productRepository,
      );
      addTearDown(harness.dispose);

      final newResult = _waitForProduct(harness.bloc, 2);

      harness.bloc.add(const HomeEvent.cityChanged(city));
      await oldSellerStarted.future;

      // حدث جديد يبطل صلاحية الطلب الأول حتى لو كانت المدينة واحدة.
      harness.bloc.add(const HomeEvent.cityChanged(city));
      await newResult;

      oldSellerResult.complete(Right<Failure, bool>(false));
      await Future<void>.delayed(Duration.zero);

      expect(_productIds(harness.bloc.state), [2]);
    });

    test(
      'ignores old product results after a new first-page request',
      () async {
        final oldProductResult =
            Completer<Either<Failure, ProductPresentationPage>>();
        final oldProductStarted = Completer<void>();

        var productCalls = 0;

        final sellerRepository = _FakeSellerRepository(
          (_) async => Right<Failure, bool>(true),
        );

        final productRepository = _FakeProductRepository(
          (_, {required limit, required offset}) {
            productCalls++;

            if (productCalls == 1) {
              oldProductStarted.complete();
              return oldProductResult.future;
            }

            return Future.value(
              Right<Failure, ProductPresentationPage>(_page([20])),
            );
          },
        );

        final harness = _createHarness(
          sellerRepository: sellerRepository,
          productRepository: productRepository,
        );
        addTearDown(harness.dispose);

        final newResult = _waitForProduct(harness.bloc, 20);

        harness.bloc.add(const HomeEvent.cityChanged(city));
        await oldProductStarted.future;

        harness.bloc.add(const HomeEvent.cityChanged(city));
        await newResult;

        oldProductResult.complete(
          Right<Failure, ProductPresentationPage>(_page([10])),
        );
        await Future<void>.delayed(Duration.zero);

        expect(_productIds(harness.bloc.state), [20]);
      },
    );

    test(
      'manual selection invalidates pending startup location detection',
      () async {
        final detectedCity = Completer<MeerCity?>();
        final detectionStarted = Completer<void>();

        final cityRepository = _FakeCityRepository();

        final sellerRepository = _FakeSellerRepository(
          (_) async => Right<Failure, bool>(true),
        );

        final productRepository = _FakeProductRepository(
          (_, {required limit, required offset}) async {
            return Right(_page([32]));
          },
        );

        final locationService = _FakeLocationService(() {
          detectionStarted.complete();
          return detectedCity.future;
        });

        final harness = _createHarness(
          sellerRepository: sellerRepository,
          productRepository: productRepository,
          cityRepository: cityRepository,
          locationService: locationService,
        );
        addTearDown(harness.dispose);

        final manualResult = _waitForProduct(harness.bloc, 32);

        harness.bloc.add(const HomeEvent.started());
        await detectionStarted.future;

        harness.bloc.add(const HomeEvent.cityChanged(city));
        await manualResult;

        // يصل تحديد الموقع بعد اختيار المستخدم.
        detectedCity.complete(city);
        await Future<void>.delayed(Duration.zero);

        // يجب أن يكون الحفظ اليدوي هو العملية الوحيدة.
        expect(cityRepository.savedCities, [city]);
        expect(_productIds(harness.bloc.state), [32]);
      },
    );

    test(
      'stale load-more cannot unlock or overwrite a newer load-more',
      () async {
        final oldPageResult =
            Completer<Either<Failure, ProductPresentationPage>>();
        final newPageResult =
            Completer<Either<Failure, ProductPresentationPage>>();

        final oldPageStarted = Completer<void>();
        final newPageStarted = Completer<void>();

        var firstPageCalls = 0;
        var nextPageCalls = 0;

        final requestedOffsets = <int>[];

        final sellerRepository = _FakeSellerRepository(
          (_) async => Right<Failure, bool>(true),
        );

        final productRepository = _FakeProductRepository(
          (_, {required limit, required offset}) {
            requestedOffsets.add(offset);

            if (offset == 0) {
              firstPageCalls++;

              final id = firstPageCalls == 1 ? 41 : 42;

              return Future.value(
                Right<Failure, ProductPresentationPage>(
                  _page(
                    [id],
                    hasMore: true,
                    nextOffset: 20,
                  ),
                ),
              );
            }

            if (offset == 20) {
              nextPageCalls++;

              if (nextPageCalls == 1) {
                oldPageStarted.complete();
                return oldPageResult.future;
              }

              if (nextPageCalls == 2) {
                newPageStarted.complete();
                return newPageResult.future;
              }
            }

            throw StateError('Unexpected offset: $offset');
          },
        );

        final harness = _createHarness(
          sellerRepository: sellerRepository,
          productRepository: productRepository,
        );
        addTearDown(harness.dispose);

        final firstPage = _waitForProduct(harness.bloc, 41);
        harness.bloc.add(const HomeEvent.productsRequested());
        await firstPage;

        // بدأ طلب الصفحة الثانية للجيل الأول.
        harness.bloc.add(const HomeEvent.loadMoreRequested());
        await oldPageStarted.future;

        // إعادة تحميل الصفحة الأولى وإبطال الطلب السابق.
        final refreshedPage = _waitForProduct(harness.bloc, 42);
        harness.bloc.add(const HomeEvent.productsRequested());
        await refreshedPage;

        // بدء طلب جديد للصفحة الثانية.
        final newLoadingState = harness.bloc.stream.firstWhere(
          (state) => state.maybeWhen(
            productsLoaded: (products, hasMore, isLoadingMore, error) {
              return products.any((item) => item.product.id == 42) &&
                  isLoadingMore;
            },
            orElse: () => false,
          ),
        );

        harness.bloc.add(const HomeEvent.loadMoreRequested());

        await Future.wait([
          newPageStarted.future,
          newLoadingState,
        ]);

        // الطلب القديم ينتهي بينما الطلب الجديد ما زال معلقًا.
        oldPageResult.complete(
          Right<Failure, ProductPresentationPage>(
            _page(
              [43],
              hasMore: true,
              nextOffset: 40,
            ),
          ),
        );

        await Future<void>.delayed(Duration.zero);

        // لا يسمح القفل بطلب ثالث.
        harness.bloc.add(const HomeEvent.loadMoreRequested());
        await Future<void>.delayed(Duration.zero);

        expect(requestedOffsets, [0, 20, 0, 20]);

        final finalPage = _waitForProduct(harness.bloc, 44);

        newPageResult.complete(
          Right<Failure, ProductPresentationPage>(
            _page([44]),
          ),
        );

        await finalPage;

        expect(_productIds(harness.bloc.state), [42, 44]);
        expect(requestedOffsets, [0, 20, 0, 20]);
      },
    );
  });
}

Future<HomeState> _waitForProduct(HomeBloc bloc, int productId) {
  return bloc.stream.firstWhere(
    (state) => state.maybeWhen(
      productsLoaded: (products, hasMore, isLoadingMore, error) {
        return products.any(
          (presentation) => presentation.product.id == productId,
        );
      },
      orElse: () => false,
    ),
  );
}

List<int?> _productIds(HomeState state) {
  return state.maybeWhen(
    productsLoaded: (products, hasMore, isLoadingMore, error) {
      return products.map((item) => item.product.id).toList();
    },
    orElse: () => <int?>[],
  );
}

ProductPresentationPage _page(
  List<int> ids, {
  bool hasMore = false,
  int? nextOffset,
}) {
  return ProductPresentationPage(
    items: ids.map(_presentation).toList(),
    hasMore: hasMore,
    nextOffset: nextOffset,
  );
}

ProductPresentation _presentation(int id) {
  return ProductPresentation(
    product: Product(
      id: id,
      sellerId: 7,
      name: 'منتج $id',
      price: 10,
      isAvailable: true,
      createdAt: DateTime.utc(2026, 1, 1).add(Duration(seconds: id)),
    ),
    sellerName: 'أسرة تجريبية',
  );
}

_HomeHarness _createHarness({
  required _FakeSellerRepository sellerRepository,
  required _FakeProductRepository productRepository,
  _FakeCityRepository? cityRepository,
  LocationService? locationService,
}) {
  final cities = cityRepository ?? _FakeCityRepository();
  final authChanges = ChangeNotifier();

  final profileStore = CurrentUserProfileStore(
    sellerRepository,
    authChanges,
    () => false,
  );

  final bloc = HomeBloc(
    productRepository,
    cities,
    locationService ?? _FakeLocationService(() async => null),
    sellerRepository,
    profileStore,
  );

  return _HomeHarness(
    bloc: bloc,
    cityRepository: cities,
    profileStore: profileStore,
    authChanges: authChanges,
  );
}

class _HomeHarness {
  const _HomeHarness({
    required this.bloc,
    required this.cityRepository,
    required this.profileStore,
    required this.authChanges,
  });

  final HomeBloc bloc;
  final _FakeCityRepository cityRepository;
  final CurrentUserProfileStore profileStore;
  final ChangeNotifier authChanges;

  Future<void> dispose() async {
    await bloc.close();
    profileStore.dispose();
    authChanges.dispose();
  }
}

class _FakeCityRepository extends CityLocalRepository {
  MeerCity _current = MeerCity.madinah;

  final List<MeerCity> savedCities = [];

  @override
  MeerCity get current => _current;

  @override
  Future<bool> load() async => false;

  @override
  Future<void> save(MeerCity city) async {
    savedCities.add(city);
    _current = city;
  }
}

class _FakeSellerRepository extends SellerRepository {
  _FakeSellerRepository(this.handler);

  final Future<Either<Failure, bool>> Function(MeerCity city) handler;

  @override
  Future<Either<Failure, bool>> hasSellersInCity({
    required MeerCity city,
  }) {
    return handler(city);
  }
}

class _FakeProductRepository extends ProductRepository {
  _FakeProductRepository(this.handler);

  final Future<Either<Failure, ProductPresentationPage>> Function(
    MeerCity city, {
    required int limit,
    required int offset,
  })
  handler;

  @override
  Future<Either<Failure, ProductPresentationPage>> getAllAvailableProducts(
    MeerCity city, {
    int limit = 20,
    int offset = 0,
  }) {
    return handler(city, limit: limit, offset: offset);
  }
}

class _FakeLocationService extends LocationService {
  _FakeLocationService(this.handler);

  final Future<MeerCity?> Function() handler;

  @override
  Future<MeerCity?> detectCity() {
    return handler();
  }
}
