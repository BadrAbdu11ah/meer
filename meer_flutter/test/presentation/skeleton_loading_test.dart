import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';
import 'package:meer_flutter/core/services/location_service.dart';
import 'package:meer_flutter/presentation/favorites/bloc/favorites_bloc.dart';
import 'package:meer_flutter/presentation/favorites/view/favorites_view.dart';
import 'package:meer_flutter/presentation/home/bloc/home_bloc.dart';
import 'package:meer_flutter/presentation/home/screen/home_screen.dart';
import 'package:meer_flutter/presentation/home/view/widgets/home_error.dart';
import 'package:meer_flutter/presentation/search/bloc/search_bloc.dart';
import 'package:meer_flutter/presentation/search/view/custom_search_delegate.dart';
import 'package:meer_flutter/presentation/seller_products/bloc/seller_products_bloc.dart';
import 'package:meer_flutter/presentation/seller_products/screen/seller_products_screen.dart';
import 'package:meer_flutter/presentation/seller_products/view/widgets/seller_product_card.dart';
import 'package:meer_flutter/presentation/seller_products/view/widgets/seller_products_empty_state.dart';
import 'package:meer_flutter/presentation/shared/widgets/product_card/product_card.dart';
import 'package:meer_flutter/presentation/shared/widgets/skeletons/product_card_skeleton.dart';
import 'package:meer_flutter/presentation/shared/widgets/skeletons/seller_product_list_skeleton.dart';
import 'package:meer_flutter/repository/favorites_repository.dart';
import 'package:meer_flutter/repository/local/city_local_repository.dart';
import 'package:meer_flutter/repository/product_repository.dart';
import 'package:meer_flutter/repository/search_repository.dart';
import 'package:meer_flutter/repository/seller_repository.dart';

void main() {
  Widget wrap(Widget child) {
    return MaterialApp(home: child);
  }

  group('HomeScreen loading states', () {
    late _Harness harness;

    setUp(() {
      harness = _Harness();
    });

    tearDown(() async {
      await harness.dispose();
    });

    Future<void> pumpHome(WidgetTester tester) {
      return tester.pumpWidget(
        wrap(
          MultiBlocProvider(
            providers: [
              BlocProvider<HomeBloc>.value(value: harness.homeBloc),
              BlocProvider<FavoritesBloc>.value(
                value: harness.favoritesBloc,
              ),
            ],
            child: const HomeScreen(),
          ),
        ),
      );
    }

    testWidgets('shows product grid skeleton during initial loading', (
      tester,
    ) async {
      await pumpHome(tester);
      await tester.pump();

      expect(find.byType(ProductCardSkeleton), findsWidgets);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(ProductCard), findsNothing);
    });

    testWidgets('shows products after a successful load', (tester) async {
      harness.productRepository.result = Right(_page([_presentation(1)]));

      await pumpHome(tester);
      await tester.runAsync(() async {
        harness.homeBloc.add(const HomeEvent.productsRequested());
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.byType(ProductCardSkeleton), findsNothing);
      expect(find.byType(ProductCard), findsOneWidget);
    });

    testWidgets('shows empty state after a successful empty load', (
      tester,
    ) async {
      harness.productRepository.result = Right(_page([]));

      await pumpHome(tester);
      await tester.runAsync(() async {
        harness.homeBloc.add(const HomeEvent.productsRequested());
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(
        find.text('لا توجد منتجات متاحة حاليًا.'),
        findsOneWidget,
      );
      expect(find.byType(ProductCardSkeleton), findsNothing);
    });

    testWidgets('shows error state when loading fails', (tester) async {
      harness.productRepository.result = Left(
        const ServerFailure('فشل تحميل المنتجات'),
      );

      await pumpHome(tester);
      await tester.runAsync(() async {
        harness.homeBloc.add(const HomeEvent.productsRequested());
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.byType(HomeError), findsOneWidget);
      expect(find.byType(ProductCardSkeleton), findsNothing);
    });
  });

  group('SearchDelegate loading states', () {
    testWidgets('shows product grid skeleton while searching', (
      tester,
    ) async {
      final repository = _FakeSearchRepository();
      final bloc = SearchBloc(repository);
      addTearDown(bloc.close);

      final delegate = CustomSearchDelegate(searchBloc: bloc)..query = 'بيتزا';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => delegate.buildResults(context),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(ProductCardSkeleton), findsWidgets);
      expect(find.byType(ProductCard), findsNothing);

      // Complete the pending search and verify results replace skeleton.
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        repository.lastCall!.complete(Right(_page([_presentation(9)])));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.byType(ProductCardSkeleton), findsNothing);
      expect(find.byType(ProductCard), findsOneWidget);
    });
  });

  group('SellerProductsScreen loading states', () {
    late _FakeSellerProductsRepository repository;
    late SellerProductsBloc bloc;

    setUp(() {
      repository = _FakeSellerProductsRepository();
      bloc = SellerProductsBloc(repository);
    });

    tearDown(() async {
      await bloc.close();
    });

    Future<void> pumpScreen(WidgetTester tester) {
      return tester.pumpWidget(
        wrap(
          BlocProvider<SellerProductsBloc>.value(
            value: bloc,
            child: const SellerProductsScreen(),
          ),
        ),
      );
    }

    testWidgets('shows list skeleton during initial loading', (
      tester,
    ) async {
      await pumpScreen(tester);
      await tester.pump();

      expect(find.byType(SellerProductListSkeleton), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(SellerProductCard), findsNothing);
    });

    testWidgets('shows products after a successful load', (tester) async {
      await pumpScreen(tester);
      await tester.runAsync(() async {
        bloc.add(const SellerProductsEvent.started());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        repository.pageCalls.single.complete(
          Right(ProductPage(items: [_product(3)], hasMore: false)),
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.byType(SellerProductListSkeleton), findsNothing);
      expect(find.byType(SellerProductCard), findsOneWidget);
    });

    testWidgets('shows empty state after a successful empty load', (
      tester,
    ) async {
      await pumpScreen(tester);
      await tester.runAsync(() async {
        bloc.add(const SellerProductsEvent.started());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        repository.pageCalls.single.complete(
          Right(ProductPage(items: const [], hasMore: false)),
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.byType(SellerProductsEmptyState), findsOneWidget);
      expect(find.byType(SellerProductListSkeleton), findsNothing);
    });

    testWidgets('shows error state with retry when loading fails', (
      tester,
    ) async {
      await pumpScreen(tester);
      await tester.runAsync(() async {
        bloc.add(const SellerProductsEvent.started());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        repository.pageCalls.single.complete(
          Left(const ServerFailure('تعذر تحميل المنتجات')),
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.text('إعادة المحاولة'), findsOneWidget);
      expect(find.byType(SellerProductListSkeleton), findsNothing);
    });
  });

  group('ProductCardSkeleton layout', () {
    Future<void> pumpSkeletonGrid(
      WidgetTester tester, {
      required double width,
      double textScale = 1.0,
    }) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        wrap(
          MediaQuery(
            data: MediaQueryData(
              textScaler: TextScaler.linear(textScale),
            ),
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: ProductGridSkeleton(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    for (final width in [320.0, 360.0]) {
      testWidgets('lays out without overflow at ${width}px width', (
        tester,
      ) async {
        await pumpSkeletonGrid(tester, width: width);

        expect(tester.takeException(), isNull);
        expect(find.byType(ProductCardSkeleton), findsWidgets);
      });
    }

    testWidgets('lays out without overflow at 1.5x text scale', (
      tester,
    ) async {
      await pumpSkeletonGrid(tester, width: 320, textScale: 1.5);

      expect(tester.takeException(), isNull);
      expect(find.byType(ProductCardSkeleton), findsWidgets);
    });
  });

  group('FavoritesView loading states', () {
    testWidgets('shows skeleton instead of empty state while loading', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(const FavoritesView(products: [], isLoading: true)),
      );

      expect(find.byType(ProductCardSkeleton), findsWidgets);
      expect(find.text('قائمة المفضلة فارغة'), findsNothing);
    });

    testWidgets('shows empty state after loading finishes empty', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(const FavoritesView(products: [], isLoading: false)),
      );

      expect(find.text('قائمة المفضلة فارغة'), findsOneWidget);
      expect(find.byType(ProductCardSkeleton), findsNothing);
    });
  });
}

Product _product(int id) {
  return Product(
    id: id,
    sellerId: 7,
    name: 'منتج $id',
    price: 10,
    isAvailable: true,
    createdAt: DateTime.utc(2026, 1, 1),
  );
}

ProductPresentation _presentation(int id) {
  return ProductPresentation(
    product: _product(id),
    sellerName: 'أسرة تجريبية',
  );
}

ProductPresentationPage _page(List<ProductPresentation> items) {
  return ProductPresentationPage(
    items: items,
    hasMore: false,
    nextOffset: null,
  );
}

class _Harness {
  _Harness()
    : productRepository = _FakeProductRepository(),
      sellerRepository = _FakeSellerRepository() {
    _profileStore = CurrentUserProfileStore(
      SellerRepository(),
      _authChanges,
      () => false,
    );
    favoritesBloc = FavoritesBloc(FavoritesRepository());
    homeBloc = HomeBloc(
      productRepository,
      CityLocalRepository(),
      LocationService(),
      sellerRepository,
      _profileStore,
    );
  }

  final _FakeProductRepository productRepository;
  final _FakeSellerRepository sellerRepository;
  late final HomeBloc homeBloc;
  late final FavoritesBloc favoritesBloc;
  final ChangeNotifier _authChanges = ChangeNotifier();
  late final CurrentUserProfileStore _profileStore;

  Future<void> dispose() async {
    await homeBloc.close();
    await favoritesBloc.close();
    _profileStore.dispose();
    _authChanges.dispose();
  }
}

class _FakeProductRepository extends ProductRepository {
  _FakeProductRepository() : super(api: _UnusedProductApi());

  Either<Failure, ProductPresentationPage> result = Right(
    ProductPresentationPage(items: const [], hasMore: false),
  );

  var calls = 0;

  @override
  Future<Either<Failure, ProductPresentationPage>> getAllAvailableProducts(
    MeerCity city, {
    int limit = 20,
    int offset = 0,
  }) {
    calls++;
    return Future.value(result);
  }
}

class _FakeSellerRepository extends SellerRepository {
  var calls = 0;

  @override
  Future<Either<Failure, bool>> hasSellersInCity({
    required MeerCity city,
  }) {
    calls++;
    return Future.value(const Right<Failure, bool>(true));
  }
}

class _UnusedProductApi implements ProductApi {
  @override
  Future<ProductPresentationPage> getAllAvailableProducts(
    MeerCity city, {
    required int limit,
    required int offset,
  }) => throw UnimplementedError();

  @override
  Future<ProductPage> getProductsBySeller(
    int sellerId, {
    required int limit,
    required int offset,
  }) => throw UnimplementedError();

  @override
  Future<ProductPage> getMyProducts({
    required int limit,
    required int offset,
  }) => throw UnimplementedError();
}

class _FakeSearchRepository extends SearchRepository {
  _FakeSearchRepository()
    : super(CityLocalRepository(), api: _UnusedSearchApi());

  Completer<Either<Failure, ProductPresentationPage>>? lastCall;

  @override
  Future<Either<Failure, ProductPresentationPage>> searchResults(
    String search, {
    int limit = 20,
    int offset = 0,
  }) {
    final call = Completer<Either<Failure, ProductPresentationPage>>();
    lastCall = call;
    return call.future;
  }
}

class _UnusedSearchApi implements SearchApi {
  @override
  Future<ProductPresentationPage> searchProducts(
    String search,
    MeerCity city, {
    required int limit,
    required int offset,
  }) => throw UnimplementedError();
}

class _FakeSellerProductsRepository extends ProductRepository {
  _FakeSellerProductsRepository() : super(api: _UnusedProductApi());

  final List<Completer<Either<Failure, ProductPage>>> pageCalls = [];

  @override
  Future<Either<Failure, ProductPage>> getMyProducts({
    int limit = 20,
    int offset = 0,
  }) {
    final call = Completer<Either<Failure, ProductPage>>();
    pageCalls.add(call);
    return call.future;
  }
}
