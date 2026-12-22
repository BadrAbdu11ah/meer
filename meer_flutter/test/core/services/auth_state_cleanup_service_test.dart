import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/constant/app_route.dart';
import 'package:meer_flutter/core/services/auth_state_cleanup_service.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';
import 'package:meer_flutter/presentation/cart/bloc/cart_bloc.dart';
import 'package:meer_flutter/presentation/favorites/bloc/favorites_bloc.dart';
import 'package:meer_flutter/repository/seller_repository.dart';

import '../../support/cart_favorites_test_fakes.dart';
import '../../support/chat_test_fakes.dart';

void main() {
  group('AuthStateCleanupService', () {
    late _AuthState auth;
    late FakeCartRepository cartRepository;
    late FakeFavoritesRepository favoritesRepository;
    late _FakeSellerRepository sellerRepository;
    late CartBloc cartBloc;
    late FavoritesBloc favoritesBloc;
    late CurrentUserProfileStore profileStore;
    late List<String> navigations;
    late int identitySwitches;
    late AuthStateCleanupService service;

    setUp(() {
      auth = _AuthState(isAuthenticated: false);
      cartRepository = FakeCartRepository();
      favoritesRepository = FakeFavoritesRepository();
      sellerRepository = _FakeSellerRepository();
      cartBloc = CartBloc(cartRepository);
      favoritesBloc = FavoritesBloc(favoritesRepository);
      profileStore = CurrentUserProfileStore(
        sellerRepository,
        auth,
        () => auth.isAuthenticated,
        authenticatedUserId: () => auth.userId,
      );
      navigations = [];
      identitySwitches = 0;
      service = AuthStateCleanupService(
        authInfoListenable: auth,
        isAuthenticated: () => auth.isAuthenticated,
        authenticatedUserId: () => auth.userId,
        cartBloc: cartBloc,
        favoritesBloc: favoritesBloc,
        profileStore: profileStore,
        onIdentitySwitch: () => identitySwitches++,
        navigate: navigations.add,
      );
    });

    tearDown(() async {
      service.dispose();
      profileStore.dispose();
      await cartBloc.close();
      await favoritesBloc.close();
      auth.dispose();
    });

    Future<void> preloadUserState() async {
      profileStore.setProfile(_profile(id: 1));

      cartBloc.add(const CartEvent.loadRequested());
      favoritesBloc.add(const FavoritesEvent.loadRequested());
      await _until(() => cartRepository.getMyCartCalls == 1);
      await _until(() => favoritesRepository.getMyFavoritesCalls == 1);

      cartRepository.completeRequest(0, Right([cartItemForTest()]));
      favoritesRepository.completeRequest(
        0,
        Right([productPresentationForTest()]),
      );
      await _until(() => cartBloc.state.items.isNotEmpty);
      await _until(() => favoritesBloc.state.products.isNotEmpty);
    }

    test('does not navigate for the initial unauthenticated state', () async {
      await preloadUserState();

      service.initialize();
      auth.notifySameState();
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(navigations, isEmpty);
      expect(cartBloc.state.items, hasLength(1));
      expect(favoritesBloc.state.products, hasLength(1));
      // المتجر نفسه يمسح الملف عند أي إشعار وهو غير مسجل — سلوك قائم.
      expect(profileStore.profile, isNull);
    });

    test(
      'authenticated to unauthenticated resets state and navigates to login once',
      () async {
        auth.signIn('user-a');
        await preloadUserState();

        service.initialize();

        auth.signOut();

        expect(navigations, [AppRoute.loginScreen]);
        expect(profileStore.profile, isNull);
        expect(identitySwitches, 0);

        final cartReset = waitForState(
          cartBloc.stream,
          (state) => state.items.isEmpty,
        );
        final favoritesReset = waitForState(
          favoritesBloc.stream,
          (state) => state.products.isEmpty,
        );
        await Future.wait([cartReset, favoritesReset]);

        // إشعارات متكررة بنفس الحالة لا تسبب تنقلًا إضافيًا.
        auth.notifySameState();
        auth.notifySameState();
        await Future<void>.delayed(const Duration(milliseconds: 10));

        expect(navigations, [AppRoute.loginScreen]);
      },
    );

    test(
      'authenticated user A to user B resets state and opens main screen',
      () async {
        auth.signIn('user-a');
        await preloadUserState();

        service.initialize();

        auth.switchUser('user-b');

        expect(navigations, [AppRoute.mainScreen]);
        expect(profileStore.profile, isNull);
        expect(identitySwitches, 1);

        final cartReset = waitForState(
          cartBloc.stream,
          (state) => state.items.isEmpty,
        );
        final favoritesReset = waitForState(
          favoritesBloc.stream,
          (state) => state.products.isEmpty,
        );
        await Future.wait([cartReset, favoritesReset]);
      },
    );

    test(
      'unauthenticated to authenticated resets defensively without navigation',
      () async {
        await preloadUserState();

        service.initialize();

        auth.signIn('user-a');

        final cartReset = waitForState(
          cartBloc.stream,
          (state) => state.items.isEmpty,
        );
        final favoritesReset = waitForState(
          favoritesBloc.stream,
          (state) => state.products.isEmpty,
        );
        await Future.wait([cartReset, favoritesReset]);

        expect(navigations, isEmpty);
        expect(profileStore.profile, isNull);
        expect(identitySwitches, 0);
      },
    );

    test('disposing stops reacting to auth changes', () async {
      auth.signIn('user-a');
      service.initialize();
      service.dispose();

      auth.signOut();
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(navigations, isEmpty);
    });
  });
}

/// حالة مصادقة قابلة للتغيير تُشبه authInfoListenable.
class _AuthState extends ChangeNotifier {
  _AuthState({required this.isAuthenticated});

  bool isAuthenticated;
  String? userId;

  void signIn(String id) {
    isAuthenticated = true;
    userId = id;
    notifyListeners();
  }

  void switchUser(String id) {
    userId = id;
    notifyListeners();
  }

  void signOut() {
    isAuthenticated = false;
    userId = null;
    notifyListeners();
  }

  void notifySameState() {
    notifyListeners();
  }
}

class _FakeSellerRepository extends SellerRepository {
  int getMyProfileCalls = 0;

  @override
  Future<Either<Failure, MeerUserProfile>> getMyProfile() {
    getMyProfileCalls++;
    return Future.value(
      Left(const ServerFailure('No profile configured.')),
    );
  }
}

MeerUserProfile _profile({required int id}) {
  return MeerUserProfile(
    id: id,
    authUserId: UuidValue.fromString(
      '00000000-0000-4000-8000-000000000001',
    ),
    fullName: 'Test User',
    phone: '966501234567',
    role: 'customer',
    createdAt: DateTime.utc(2026),
  );
}

/// ينتظر حتى يتحقق الشرط أو تنتهي مهلة قصيرة.
Future<void> _until(bool Function() condition) async {
  for (var i = 0; i < 200 && !condition(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 1));
  }
}
