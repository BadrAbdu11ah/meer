import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';
import 'package:meer_flutter/repository/seller_repository.dart';

void main() {
  late _AuthChanges authChanges;
  late _FakeSellerRepository sellerRepository;
  late CurrentUserProfileStore store;

  setUp(() {
    authChanges = _AuthChanges();
    sellerRepository = _FakeSellerRepository();
    store = CurrentUserProfileStore(
      sellerRepository,
      authChanges,
      () => authChanges.isAuthenticated,
      authenticatedUserId: () => authChanges.userId,
    );
  });

  tearDown(() {
    store.dispose();
    authChanges.dispose();
  });

  test(
    'loads and caches the profile for a restored authenticated session',
    () async {
      final profile = _profile(id: 42);
      sellerRepository.profileResult = Right(profile);

      final result = await store.getOrLoadProfile();

      result.fold(
        (failure) => fail(failure.message),
        (loadedProfile) => expect(loadedProfile, same(profile)),
      );
      expect(store.profile, same(profile));
      expect(store.profileId, 42);
      expect(sellerRepository.getMyProfileCalls, 1);
    },
  );

  test('shares one lookup between concurrent profile requests', () async {
    final response = Completer<Either<Failure, MeerUserProfile>>();
    sellerRepository.profileHandler = () => response.future;

    final firstRequest = store.getOrLoadProfile();
    final secondRequest = store.getOrLoadProfile();

    expect(sellerRepository.getMyProfileCalls, 1);
    response.complete(Right(_profile(id: 43)));
    await Future.wait([firstRequest, secondRequest]);
    expect(store.profileId, 43);
  });

  test(
    'reuses the cached profile when opening multiple conversations',
    () async {
      final profile = _profile(id: 44);
      sellerRepository.profileResult = Right(profile);

      final first = await store.getOrLoadProfile();
      final second = await store.getOrLoadProfile();

      expect(
        first.getOrElse((_) => throw StateError('Profile load failed')),
        same(profile),
      );
      expect(
        second.getOrElse((_) => throw StateError('Profile load failed')),
        same(profile),
      );
      expect(sellerRepository.getMyProfileCalls, 1);
    },
  );

  test(
    'does not load a profile after the authentication session is cleared',
    () async {
      authChanges.isAuthenticated = false;

      final result = await store.getOrLoadProfile();

      expect(result.isLeft(), isTrue);
      expect(sellerRepository.getMyProfileCalls, 0);
    },
  );

  test(
    'clears the cached profile when authentication is invalidated',
    () async {
      store.setProfile(_profile(id: 45));

      authChanges.isAuthenticated = false;
      authChanges.notifyListeners();

      expect(store.profile, isNull);
      expect(store.profileId, isNull);
    },
  );

  test(
    'clears the cached profile on a direct user identity change',
    () async {
      store.setProfile(_profile(id: 46));

      // انتقال مباشر بين حسابين دون المرور بحالة الخروج.
      authChanges.userId = 'user-b';
      authChanges.notifyListeners();

      expect(store.profile, isNull);
      expect(store.profileId, isNull);
    },
  );

  test(
    'an in-flight profile load cannot repopulate after identity change',
    () async {
      final pending = Completer<Either<Failure, MeerUserProfile>>();
      sellerRepository.profileHandler = () => pending.future;

      final firstRequest = store.getOrLoadProfile();
      expect(sellerRepository.getMyProfileCalls, 1);

      authChanges.userId = 'user-b';
      authChanges.notifyListeners();

      pending.complete(Right(_profile(id: 47)));
      final result = await firstRequest;

      expect(result.isLeft(), isTrue);
      expect(store.profile, isNull);
      expect(store.profileId, isNull);
    },
  );
}

class _AuthChanges extends ChangeNotifier {
  bool isAuthenticated = true;
  String? userId = 'user-a';
}

class _FakeSellerRepository extends SellerRepository {
  int getMyProfileCalls = 0;
  Either<Failure, MeerUserProfile> profileResult = Left(
    const ServerFailure('No profile configured.'),
  );
  Future<Either<Failure, MeerUserProfile>> Function()? profileHandler;

  @override
  Future<Either<Failure, MeerUserProfile>> getMyProfile() {
    getMyProfileCalls++;
    return profileHandler?.call() ?? Future.value(profileResult);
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
