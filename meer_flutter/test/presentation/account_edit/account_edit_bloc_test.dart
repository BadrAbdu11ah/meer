import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';
import 'package:meer_flutter/core/services/location_service.dart';
import 'package:meer_flutter/presentation/account_edit/bloc/account_edit_bloc.dart';
import 'package:meer_flutter/repository/auth_repository.dart';
import 'package:meer_flutter/repository/seller_repository.dart';

MeerUserProfile _profile({
  String fullName = 'مستخدم تجريبي',
  String? address,
  double? latitude,
  double? longitude,
}) {
  return MeerUserProfile(
    id: 7,
    fullName: fullName,
    phone: '966500000001',
    role: 'customer',
    address: address,
    latitude: latitude,
    longitude: longitude,
    createdAt: DateTime.utc(2026),
  );
}

LinkedAuthMethods _methods({
  bool phoneLinked = true,
  bool googleLinked = false,
}) {
  return LinkedAuthMethods(
    phoneLinked: phoneLinked,
    googleLinked: googleLinked,
  );
}

GoogleMergeConfirmationDetails _mergeDetails() {
  return GoogleMergeConfirmationDetails(
    primaryDisplayName: 'متجر العائلة',
    primaryIsSeller: true,
    expiresAt: DateTime.utc(2026, 12, 26, 13),
  );
}

class _FakeSellerRepository extends Fake implements SellerRepository {
  Either<Failure, MeerUserProfile> updateResult = Right(_profile());
  Completer<Either<Failure, MeerUserProfile>>? updateGate;

  final updateCalls =
      <
        ({
          String fullName,
          String? address,
          double? latitude,
          double? longitude,
        })
      >[];

  @override
  Future<Either<Failure, MeerUserProfile>> updateMyAccountProfile({
    required String fullName,
    String? address,
    double? latitude,
    double? longitude,
  }) async {
    updateCalls.add((
      fullName: fullName,
      address: address,
      latitude: latitude,
      longitude: longitude,
    ));

    final gate = updateGate;
    if (gate != null) return gate.future;

    return updateResult;
  }
}

class _FakeAuthRepository extends Fake implements AuthRepository {
  Either<Failure, LinkedAuthMethods> methodsResult = Right(_methods());
  GoogleLinkResult linkResult = GoogleLinkSucceeded(
    _methods(googleLinked: true),
  );
  Completer<GoogleLinkResult>? linkGate;
  GoogleLinkResult confirmResult = const GoogleLinkMerged();
  Completer<GoogleLinkResult>? confirmGate;

  var confirmCalls = 0;
  var cancelCalls = 0;

  var methodsCalls = 0;
  var linkCalls = 0;

  @override
  Future<Either<Failure, LinkedAuthMethods>> getLinkedAuthMethods() async {
    methodsCalls++;
    return methodsResult;
  }

  @override
  Future<GoogleLinkResult> linkGoogleAccount() async {
    linkCalls++;
    final gate = linkGate;
    if (gate != null) return gate.future;
    return linkResult;
  }

  @override
  Future<GoogleLinkResult> confirmGoogleAccountMerge() async {
    confirmCalls++;

    final gate = confirmGate;
    if (gate != null) return gate.future;

    return confirmResult;
  }

  @override
  void cancelGoogleAccountMerge() {
    cancelCalls++;
  }
}

class _FakeLocationService extends Fake implements LocationService {
  ({double latitude, double longitude})? coordinates;
  Completer<({double latitude, double longitude})?>? coordinatesGate;
  var calls = 0;

  @override
  Future<({double latitude, double longitude})?> currentCoordinates() async {
    calls++;
    final gate = coordinatesGate;
    if (gate != null) return gate.future;
    return coordinates;
  }
}

class _FakeProfileStore extends Fake implements CurrentUserProfileStore {
  Either<Failure, MeerUserProfile> loadResult = Right(_profile());
  Either<Failure, MeerUserProfile> refreshResult = Right(_profile());
  MeerUserProfile? storedProfile;
  var setProfileCalls = 0;
  var refreshCalls = 0;

  @override
  Future<Either<Failure, MeerUserProfile>> getOrLoadProfile() async {
    return loadResult;
  }

  @override
  Future<Either<Failure, MeerUserProfile>> refreshProfile() async {
    refreshCalls++;
    return refreshResult;
  }

  @override
  void setProfile(MeerUserProfile profile) {
    setProfileCalls++;
    storedProfile = profile;
  }
}

void main() {
  late _FakeSellerRepository sellerRepository;
  late _FakeAuthRepository authRepository;
  late _FakeLocationService locationService;
  late _FakeProfileStore profileStore;
  late AccountEditBloc bloc;

  setUp(() {
    sellerRepository = _FakeSellerRepository();
    authRepository = _FakeAuthRepository();
    locationService = _FakeLocationService();
    profileStore = _FakeProfileStore();
    bloc = AccountEditBloc(
      sellerRepository,
      authRepository,
      locationService,
      profileStore,
    );
  });

  tearDown(() => bloc.close());

  Future<void> startAndSettle() async {
    bloc.add(const AccountEditEvent.started());
    await pumpEventQueue();
  }

  bool isReady() {
    return bloc.state.maybeWhen(
      ready: (_, _) => true,
      orElse: () => false,
    );
  }

  group('started', () {
    test('loads profile and auth methods into ready state', () async {
      await startAndSettle();

      expect(isReady(), isTrue);
      expect(authRepository.methodsCalls, 1);
    });

    test('profile load failure produces loadError', () async {
      profileStore.loadResult = const Left(
        AuthFailure('تعذر تحميل الملف الشخصي'),
      );

      await startAndSettle();

      expect(
        bloc.state.maybeWhen(
          loadError: (_) => true,
          orElse: () => false,
        ),
        isTrue,
      );
    });
  });

  group('saveRequested', () {
    test('success updates the profile store and emits saved', () async {
      final updated = _profile(
        fullName: 'الاسم المحدث',
        address: 'حي العليا',
        latitude: 24.7,
        longitude: 46.6,
      );
      sellerRepository.updateResult = Right(updated);

      await startAndSettle();

      bloc.add(
        const AccountEditEvent.saveRequested(
          fullName: '  الاسم المحدث  ',
          address: 'حي العليا',
          latitude: 24.7,
          longitude: 46.6,
        ),
      );
      await pumpEventQueue();

      expect(sellerRepository.updateCalls, hasLength(1));
      expect(
        sellerRepository.updateCalls.single,
        (
          fullName: '  الاسم المحدث  ',
          address: 'حي العليا',
          latitude: 24.7,
          longitude: 46.6,
        ),
      );
      expect(profileStore.setProfileCalls, 1);
      expect(profileStore.storedProfile, same(updated));
      expect(
        bloc.state.maybeWhen(
          saved: (_) => true,
          orElse: () => false,
        ),
        isTrue,
      );
    });

    test('clearing the location sends null address and coordinates', () async {
      await startAndSettle();

      bloc.add(
        const AccountEditEvent.saveRequested(
          fullName: 'مستخدم تجريبي',
          address: null,
          latitude: null,
          longitude: null,
        ),
      );
      await pumpEventQueue();

      expect(
        sellerRepository.updateCalls.single,
        (
          fullName: 'مستخدم تجريبي',
          address: null,
          latitude: null,
          longitude: null,
        ),
      );
    });

    test('failure emits saveError then returns to ready', () async {
      sellerRepository.updateResult = const Left(
        ServerFailure('تعذر حفظ بيانات الحساب. حاول مرة أخرى.'),
      );

      final states = <AccountEditState>[];
      final sub = bloc.stream.listen(states.add);

      await startAndSettle();
      states.clear();

      bloc.add(
        const AccountEditEvent.saveRequested(
          fullName: 'اسم',
          address: null,
          latitude: null,
          longitude: null,
        ),
      );
      await pumpEventQueue();

      expect(
        states.any(
          (s) => s.maybeWhen(saveError: (_) => true, orElse: () => false),
        ),
        isTrue,
      );
      expect(isReady(), isTrue);
      expect(profileStore.setProfileCalls, 0);

      await sub.cancel();
    });

    test('overlapping saves are ignored while one is in progress', () async {
      sellerRepository.updateGate = Completer();

      await startAndSettle();

      bloc.add(
        const AccountEditEvent.saveRequested(
          fullName: 'اسم',
          address: null,
          latitude: null,
          longitude: null,
        ),
      );
      bloc.add(
        const AccountEditEvent.saveRequested(
          fullName: 'اسم آخر',
          address: null,
          latitude: null,
          longitude: null,
        ),
      );
      await pumpEventQueue();

      expect(sellerRepository.updateCalls, hasLength(1));

      sellerRepository.updateGate!.complete(Right(_profile()));
      await pumpEventQueue();
    });
  });

  group('currentLocationRequested', () {
    test('stores the returned coordinates via locationFound', () async {
      locationService.coordinates = (latitude: 24.7, longitude: 46.6);

      final found = <(double, double)>[];
      final sub = bloc.stream.listen((state) {
        state.maybeWhen(
          locationFound: (lat, long) => found.add((lat, long)),
          orElse: () {},
        );
      });

      await startAndSettle();

      bloc.add(const AccountEditEvent.currentLocationRequested());
      await pumpEventQueue();

      expect(found, [(24.7, 46.6)]);
      expect(isReady(), isTrue);

      await sub.cancel();
    });

    test('denied permission produces locationError and stays ready', () async {
      locationService.coordinates = null;

      final errors = <String>[];
      final sub = bloc.stream.listen((state) {
        state.maybeWhen(
          locationError: errors.add,
          orElse: () {},
        );
      });

      await startAndSettle();

      bloc.add(const AccountEditEvent.currentLocationRequested());
      await pumpEventQueue();

      expect(errors, hasLength(1));
      expect(isReady(), isTrue);

      await sub.cancel();
    });
  });

  group('googleLinkRequested', () {
    test('success refreshes auth methods and keeps the session data', () async {
      authRepository.linkResult = GoogleLinkSucceeded(
        _methods(googleLinked: true),
      );

      await startAndSettle();

      bloc.add(const AccountEditEvent.googleLinkRequested());
      await pumpEventQueue();

      expect(authRepository.linkCalls, 1);
      expect(isReady(), isTrue);

      final ready = bloc.state.maybeWhen(
        ready: (_, methods) => methods,
        orElse: () => null,
      );
      expect(ready?.googleLinked, isTrue);
      expect(ready?.phoneLinked, isTrue);
    });

    test('cancellation returns to ready without error', () async {
      authRepository.linkResult = const GoogleLinkCancelled();

      final cancelled = <bool>[];
      final sub = bloc.stream.listen((state) {
        cancelled.add(
          state.maybeWhen(
            googleLinkCancelled: () => true,
            orElse: () => false,
          ),
        );
      });

      await startAndSettle();

      bloc.add(const AccountEditEvent.googleLinkRequested());
      await pumpEventQueue();

      expect(authRepository.linkCalls, 1);
      expect(cancelled, contains(true));
      expect(isReady(), isTrue);

      await sub.cancel();
    });

    test('failure emits googleLinkError with the mapped message', () async {
      authRepository.linkResult = const GoogleLinkFailed(
        AuthFailure('يجب توثيق رقم الهاتف قبل ربط حساب Google.'),
      );

      final errors = <String>[];
      final sub = bloc.stream.listen((state) {
        state.maybeWhen(
          googleLinkError: errors.add,
          orElse: () {},
        );
      });

      await startAndSettle();

      bloc.add(const AccountEditEvent.googleLinkRequested());
      await pumpEventQueue();

      expect(errors, ['يجب توثيق رقم الهاتف قبل ربط حساب Google.']);
      expect(isReady(), isTrue);

      await sub.cancel();
    });
  });

  group('googleMergeConfirmation', () {
    test('link request emits confirmation details without merging', () async {
      final details = _mergeDetails();
      authRepository.linkResult = GoogleLinkMergeConfirmationRequired(details);

      final emittedDetails = <GoogleMergeConfirmationDetails>[];
      final sub = bloc.stream.listen((state) {
        state.maybeWhen(
          googleMergeConfirmationRequired: emittedDetails.add,
          orElse: () {},
        );
      });

      await startAndSettle();

      bloc.add(const AccountEditEvent.googleLinkRequested());
      await pumpEventQueue();

      expect(authRepository.linkCalls, 1);
      expect(authRepository.confirmCalls, 0);
      expect(emittedDetails, hasLength(1));
      expect(emittedDetails.single, same(details));
      expect(
        bloc.state.maybeWhen(
          googleMergeConfirmationRequired: (actualDetails) =>
              identical(actualDetails, details),
          orElse: () => false,
        ),
        isTrue,
      );

      await sub.cancel();
    });

    test('accepted confirmation completes the merge', () async {
      authRepository.linkResult = GoogleLinkMergeConfirmationRequired(
        _mergeDetails(),
      );
      authRepository.confirmResult = const GoogleLinkMerged();

      await startAndSettle();

      bloc.add(const AccountEditEvent.googleLinkRequested());
      await pumpEventQueue();

      bloc.add(
        const AccountEditEvent.googleMergeConfirmationAccepted(),
      );
      await pumpEventQueue();

      expect(authRepository.confirmCalls, 1);
      expect(
        bloc.state.maybeWhen(
          googleMergeCompleted: () => true,
          orElse: () => false,
        ),
        isTrue,
      );
    });

    test('confirmation failure emits error and returns to ready', () async {
      authRepository.linkResult = GoogleLinkMergeConfirmationRequired(
        _mergeDetails(),
      );
      authRepository.confirmResult = const GoogleLinkFailed(
        AuthFailure('تعذر تأكيد الدمج'),
      );

      final errors = <String>[];
      final sub = bloc.stream.listen((state) {
        state.maybeWhen(
          googleLinkError: errors.add,
          orElse: () {},
        );
      });

      await startAndSettle();

      bloc.add(const AccountEditEvent.googleLinkRequested());
      await pumpEventQueue();

      bloc.add(
        const AccountEditEvent.googleMergeConfirmationAccepted(),
      );
      await pumpEventQueue();

      expect(authRepository.confirmCalls, 1);
      expect(errors, ['تعذر تأكيد الدمج']);
      expect(isReady(), isTrue);

      await sub.cancel();
    });

    test(
      'cancelled confirmation clears pending request and returns to ready',
      () async {
        authRepository.linkResult = GoogleLinkMergeConfirmationRequired(
          _mergeDetails(),
        );

        final cancelledStates = <bool>[];
        final sub = bloc.stream.listen((state) {
          cancelledStates.add(
            state.maybeWhen(
              googleLinkCancelled: () => true,
              orElse: () => false,
            ),
          );
        });

        await startAndSettle();

        bloc.add(const AccountEditEvent.googleLinkRequested());
        await pumpEventQueue();

        bloc.add(
          const AccountEditEvent.googleMergeConfirmationCancelled(),
        );
        await pumpEventQueue();

        expect(authRepository.cancelCalls, 1);
        expect(authRepository.confirmCalls, 0);
        expect(cancelledStates, contains(true));
        expect(isReady(), isTrue);

        await sub.cancel();
      },
    );
  });

  group('operation exclusion', () {
    test(
      'saving rejects location and Google linking until it completes',
      () async {
        sellerRepository.updateGate = Completer();
        await startAndSettle();

        bloc.add(
          const AccountEditEvent.saveRequested(
            fullName: 'اسم',
            address: null,
            latitude: null,
            longitude: null,
          ),
        );
        await pumpEventQueue();

        bloc.add(const AccountEditEvent.currentLocationRequested());
        bloc.add(const AccountEditEvent.googleLinkRequested());
        await pumpEventQueue();

        expect(locationService.calls, 0);
        expect(authRepository.linkCalls, 0);

        sellerRepository.updateGate!.complete(Right(_profile()));
        await pumpEventQueue();
        expect(
          bloc.state.maybeWhen(
            saved: (_) => true,
            orElse: () => false,
          ),
          isTrue,
        );

        // The operation lock must be released in finally after saving.
        locationService.coordinates = (latitude: 24.7, longitude: 46.6);
        bloc.add(const AccountEditEvent.currentLocationRequested());
        await pumpEventQueue();

        expect(locationService.calls, 1);
        expect(isReady(), isTrue);
      },
    );

    test(
      'locating rejects saving and Google linking until it completes',
      () async {
        locationService.coordinatesGate = Completer();
        await startAndSettle();

        bloc.add(const AccountEditEvent.currentLocationRequested());
        await pumpEventQueue();
        expect(locationService.calls, 1);

        bloc.add(
          const AccountEditEvent.saveRequested(
            fullName: 'اسم',
            address: null,
            latitude: null,
            longitude: null,
          ),
        );
        bloc.add(const AccountEditEvent.googleLinkRequested());
        await pumpEventQueue();

        expect(sellerRepository.updateCalls, isEmpty);
        expect(authRepository.linkCalls, 0);

        locationService.coordinatesGate!.complete(
          (latitude: 24.7, longitude: 46.6),
        );
        await pumpEventQueue();
        expect(isReady(), isTrue);
      },
    );

    test(
      'Google linking rejects saving and location until it completes',
      () async {
        authRepository.linkGate = Completer();
        await startAndSettle();

        bloc.add(const AccountEditEvent.googleLinkRequested());
        await pumpEventQueue();
        expect(authRepository.linkCalls, 1);

        bloc.add(
          const AccountEditEvent.saveRequested(
            fullName: 'اسم',
            address: null,
            latitude: null,
            longitude: null,
          ),
        );
        bloc.add(const AccountEditEvent.currentLocationRequested());
        await pumpEventQueue();

        expect(sellerRepository.updateCalls, isEmpty);
        expect(locationService.calls, 0);

        authRepository.linkGate!.complete(
          GoogleLinkSucceeded(_methods(googleLinked: true)),
        );
        await pumpEventQueue();
        expect(isReady(), isTrue);
      },
    );
  });
}
