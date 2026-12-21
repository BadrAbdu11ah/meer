import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/id/injection.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';
import 'package:meer_flutter/core/services/location_service.dart';
import 'package:meer_flutter/core/services/notification_registration_service.dart';
import 'package:meer_flutter/core/theme/app_theme.dart';
import 'package:meer_flutter/presentation/cart/bloc/cart_bloc.dart';
import 'package:meer_flutter/presentation/cart/models/cart_item.dart';
import 'package:meer_flutter/presentation/favorites/bloc/favorites_bloc.dart';
import 'package:meer_flutter/presentation/home/bloc/home_bloc.dart';
import 'package:meer_flutter/presentation/main/bloc/main_bloc.dart';
import 'package:meer_flutter/presentation/main/screen/main_screen.dart';
import 'package:meer_flutter/presentation/product_details/view/product_details_view.dart';
import 'package:meer_flutter/presentation/product_details/view/widgets/products_details_availability.dart';
import 'package:meer_flutter/presentation/shared/widgets/product_card/widgets/product_card_favorite_button.dart';
import 'package:meer_flutter/presentation/shared/widgets/product_card/widgets/product_card_image.dart';
import 'package:meer_flutter/repository/cart_repository.dart';
import 'package:meer_flutter/repository/favorites_repository.dart';
import 'package:meer_flutter/repository/local/city_local_repository.dart';
import 'package:meer_flutter/repository/product_repository.dart';
import 'package:meer_flutter/repository/seller_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

Product _product() {
  return Product(
    id: 1,
    sellerId: 2,
    name: 'منتج تجريبي',
    price: 10,
    isAvailable: true,
    createdAt: DateTime.utc(2026, 1, 1),
  );
}

void _expectNear(double actual, double expected) {
  expect(actual, closeTo(expected, 1.5));
}

void main() {
  group('ProductCardImage favorite button', () {
    Future<void> pumpCard(WidgetTester tester, TextDirection direction) {
      return tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: direction,
            child: Scaffold(
              body: SizedBox(
                height: 200,
                child: ProductCardImage(
                  imageUrl: null,
                  isFavorite: false,
                  onFavoriteTap: () {},
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('positions the favorite button at the end edge in RTL', (
      tester,
    ) async {
      await pumpCard(tester, TextDirection.rtl);

      final stackRect = tester.getRect(
        find.descendant(
          of: find.byType(ProductCardImage),
          matching: find.byType(Stack),
        ),
      );
      final buttonRect = tester.getRect(
        find.byType(ProductCardFavoriteButton),
      );

      _expectNear(buttonRect.left, stackRect.left + 8);
      expect(buttonRect.center.dx, lessThan(stackRect.center.dx));
    });

    testWidgets('positions the favorite button at the end edge in LTR', (
      tester,
    ) async {
      await pumpCard(tester, TextDirection.ltr);

      final stackRect = tester.getRect(
        find.descendant(
          of: find.byType(ProductCardImage),
          matching: find.byType(Stack),
        ),
      );
      final buttonRect = tester.getRect(
        find.byType(ProductCardFavoriteButton),
      );

      _expectNear(buttonRect.right, stackRect.right - 8);
      expect(buttonRect.center.dx, greaterThan(stackRect.center.dx));
    });
  });

  group('ProductDetailsView overlay buttons', () {
    Future<void> pumpDetails(
      WidgetTester tester,
      TextDirection direction,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Directionality(
                      textDirection: direction,
                      child: Scaffold(
                        body: ProductDetailsView(
                          product: _product(),
                          sellerName: 'أسرة النور',
                          onSellerTap: () {},
                        ),
                      ),
                    ),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    Rect stackRect(WidgetTester tester) {
      return tester.getRect(
        find.descendant(
          of: find.byType(SingleChildScrollView),
          matching: find.byType(Stack),
        ),
      );
    }

    Rect backButtonRect(WidgetTester tester) {
      return tester.getRect(
        find.ancestor(
          of: find.byIcon(Icons.arrow_back),
          matching: find.byType(CircleAvatar),
        ),
      );
    }

    Rect availabilityRect(WidgetTester tester) {
      return tester.getRect(find.byType(ProductsDetailsAvailability));
    }

    testWidgets('places back button at start and chip at end in RTL', (
      tester,
    ) async {
      await pumpDetails(tester, TextDirection.rtl);

      final stack = stackRect(tester);
      final back = backButtonRect(tester);
      final availability = availabilityRect(tester);

      _expectNear(back.right, stack.right - 12);
      _expectNear(availability.left, stack.left + 12);
      expect(back.center.dx, greaterThan(stack.center.dx));
      expect(availability.center.dx, lessThan(stack.center.dx));
    });

    testWidgets('places back button at start and chip at end in LTR', (
      tester,
    ) async {
      await pumpDetails(tester, TextDirection.ltr);

      final stack = stackRect(tester);
      final back = backButtonRect(tester);
      final availability = availabilityRect(tester);

      _expectNear(back.left, stack.left + 12);
      _expectNear(availability.right, stack.right - 12);
      expect(back.center.dx, lessThan(stack.center.dx));
      expect(availability.center.dx, greaterThan(stack.center.dx));
    });
  });

  group('MainScreen cart badge', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues(const {});

      sl
        ..registerSingleton<NotificationRegistrationService>(
          _FakeNotificationRegistrationService(),
        )
        ..registerFactory<HomeBloc>(
          () => HomeBloc(
            ProductRepository(),
            CityLocalRepository(),
            LocationService(),
            SellerRepository(),
            CurrentUserProfileStore(
              SellerRepository(),
              ValueNotifier<int>(0),
              () => false,
            ),
          ),
        );
    });

    tearDown(() async {
      await sl.reset();
    });

    Future<void> pumpMain(
      WidgetTester tester,
      TextDirection direction, {
      ThemeData? theme,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Directionality(
            textDirection: direction,
            child: MultiBlocProvider(
              providers: [
                BlocProvider(create: (_) => MainBloc()),
                BlocProvider(
                  create: (_) => CartBloc(_FakeCartRepository()),
                ),
                BlocProvider(
                  create: (_) => FavoritesBloc(FavoritesRepository()),
                ),
              ],
              child: const MainScreen(),
            ),
          ),
        ),
      );

      // pumpAndSettle never settles because the home tab shows a loading
      // indicator while its blocs resolve; pump frames manually instead.
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    Finder badgeFinder() {
      return find.descendant(
        of: find.byType(FloatingActionButton),
        matching: find.text('3'),
      );
    }

    testWidgets('positions the badge at the end edge in RTL', (tester) async {
      await pumpMain(tester, TextDirection.rtl);

      expect(badgeFinder(), findsOneWidget);

      final stackRect = tester.getRect(
        find.descendant(
          of: find.byType(FloatingActionButton),
          matching: find.byType(Stack),
        ),
      );
      final badgeRect = tester.getRect(
        find.ancestor(
          of: badgeFinder(),
          matching: find.byType(Container),
        ),
      );

      _expectNear(badgeRect.left, stackRect.left - 12);
      expect(badgeRect.center.dx, lessThan(stackRect.center.dx));
    });

    testWidgets('positions the badge at the end edge in LTR', (tester) async {
      await pumpMain(tester, TextDirection.ltr);

      expect(badgeFinder(), findsOneWidget);

      final stackRect = tester.getRect(
        find.descendant(
          of: find.byType(FloatingActionButton),
          matching: find.byType(Stack),
        ),
      );
      final badgeRect = tester.getRect(
        find.ancestor(
          of: badgeFinder(),
          matching: find.byType(Container),
        ),
      );

      _expectNear(badgeRect.right, stackRect.right + 12);
      expect(badgeRect.center.dx, greaterThan(stackRect.center.dx));
    });

    for (final brightness in Brightness.values) {
      testWidgets('badge text uses onPrimary in $brightness theme', (
        tester,
      ) async {
        final themeData = AppTheme.build(brightness);
        await pumpMain(
          tester,
          TextDirection.rtl,
          theme: themeData,
        );

        final badgeText = tester.widget<Text>(badgeFinder());
        expect(badgeText.style?.color, themeData.colorScheme.onPrimary);
      });
    }
  });
}

class _FakeCartRepository extends CartRepository {
  @override
  Future<Either<Failure, List<CartItem>>> getMyCart() async {
    return Right([
      CartItem(product: _product(), sellerName: 'أسرة النور', quantity: 3),
    ]);
  }
}

class _FakeNotificationRegistrationService
    implements NotificationRegistrationService {
  @override
  Future<void> handleAfterLogin() async {}

  @override
  Future<void> initialize() async {}

  @override
  Future<void> unregisterCurrentInstallation() async {}

  @override
  Future<bool> enableNotifications() async => false;

  @override
  void resumeAfterSignOutFailure() {}

  @override
  Future<void> dispose() async {}
}
