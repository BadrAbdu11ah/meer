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

PhoneMergeConfirmationDetails _phoneMergeDetails() {
  return PhoneMergeConfirmationDetails(
    secondaryDisplayName: 'حساب هاتف قديم',
    secondaryIsSeller: true,
    expiresAt: DateTime.utc(2026, 12, 27, 13),
  );
}

LinkedAuthMethods _phoneLinkedMethods() {
  return _methods(phoneLinked: true, googleLinked: true);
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

  Either<Failure, bool> sendOtpResult = const Right(true);
  Completer<Either<Failure, bool>>? sendOtpGate;
  final sendOtpPhones = <String>[];

  PhoneLinkResult verifyResult = PhoneLinkLinked(_phoneLinkedMethods());
  Completer<PhoneLinkResult>? verifyGate;
  final verifyCalls = <({String phone, String code})>[];

  PhoneLinkResult phoneConfirmResult = PhoneLinkMergeCompleted(
    _phoneLinkedMethods(),
  );
  Completer<PhoneLinkResult>? phoneConfirmGate;
  var phoneConfirmCalls = 0;
  var phoneCancelCalls = 0;

  LinkedAuthMethods? phoneMergeRefreshResult;
  var phoneMergeRefreshCalls = 0;
  var phoneMergeRefreshPending = false;

  @override
  Future<Either<Failure, LinkedAuthMethods>> getLinkedAuthMethods() async {
    methodsCalls++;
    return methodsResult;
  }

  @override
  Future<Either<Failure, bool>> sendOtp({required String phone}) async {
    sendOtpPhones.add(phone);

    final gate = sendOtpGate;
    if (gate != null) return gate.future;

    return sendOtpResult;
  }

  @override
  Future<PhoneLinkResult> verifyPhoneLinkOtp({
    required String phone,
    required String code,
  }) async {
    verifyCalls.add((phone: phone, code: code));

    final gate = verifyGate;
    if (gate != null) return gate.future;

    return verifyResult;
  }

  @override
  Future<PhoneLinkResult> confirmPhoneAccountMerge() async {
    phoneConfirmCalls++;

    final gate = phoneConfirmGate;
    if (gate != null) return gate.future;

    return phoneConfirmResult;
  }

  @override
  void cancelPhoneAccountMerge() {
    phoneCancelCalls++;
  }

  @override
  bool get phoneMergeAuthMethodsRefreshPending => phoneMergeRefreshPending;

  @override
  Future<LinkedAuthMethods?> refreshPhoneMergeAuthMethods() async {
    phoneMergeRefreshCalls++;
    final result = phoneMergeRefreshResult;

    // يحاكي المستودع: النجاح المؤكد يمسح التحديث المعلق.
    if (result != null) phoneMergeRefreshPending = false;

    return result;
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

    test(
      'pending phone merge recovery updates methods and profile on match',
      () async {
        authRepository.methodsResult = Right(
          _methods(phoneLinked: false, googleLinked: true),
        );
        authRepository.phoneMergeRefreshPending = true;
        authRepository.phoneMergeRefreshResult = _phoneLinkedMethods();

        await startAndSettle();

        expect(isReady(), isTrue);
        expect(authRepository.phoneMergeRefreshCalls, 1);
        expect(authRepository.phoneMergeRefreshPending, isFalse);
        expect(profileStore.refreshCalls, 1);

        final ready = bloc.state.maybeWhen(
          ready: (_, methods) => methods,
          orElse: () => null,
        );
        expect(ready?.phoneLinked, isTrue);
        expect(ready?.googleLinked, isTrue);
      },
    );

    test(
      'pending phone merge recovery keeps screen usable on mismatch',
      () async {
        authRepository.methodsResult = Right(
          _methods(phoneLinked: false, googleLinked: true),
        );
        authRepository.phoneMergeRefreshPending = true;
        // الجلب المتحقق يعيد null: الرقم المرتبط ليس المستهدف
        // أو تعذر الاتصال — في كلتا الحالتين لا نجاح مُعلن.
        authRepository.phoneMergeRefreshResult = null;

        await startAndSettle();

        // الشاشة تُفتح بالبيانات المحمّلة رغم فشل الاسترداد.
        expect(isReady(), isTrue);
        expect(authRepository.phoneMergeRefreshCalls, 1);
        expect(authRepository.phoneMergeRefreshPending, isTrue);
        expect(authRepository.phoneConfirmCalls, 0);
        expect(profileStore.refreshCalls, 0);

        final ready = bloc.state.maybeWhen(
          ready: (_, methods) => methods,
          orElse: () => null,
        );
        expect(ready?.phoneLinked, isFalse);
      },
    );

    test('no pending phone merge skips the recovery path', () async {
      await startAndSettle();

      expect(isReady(), isTrue);
      expect(authRepository.phoneMergeRefreshCalls, 0);
    });

    test(
      'reopening after a failed recovery retries without remerging',
      () async {
        authRepository.methodsResult = Right(
          _methods(phoneLinked: false, googleLinked: true),
        );
        authRepository.phoneMergeRefreshPending = true;
        authRepository.phoneMergeRefreshResult = null;

        await startAndSettle();
        expect(isReady(), isTrue);
        expect(authRepository.phoneMergeRefreshCalls, 1);

        // إعادة الفتح بعد عودة الاتصال: محاولة استرداد جديدة
        // تتحقق من الرقم وتحدّث الحالة — دون تنفيذ الدمج مجددًا.
        authRepository.phoneMergeRefreshResult = _phoneLinkedMethods();

        bloc.add(const AccountEditEvent.started());
        await pumpEventQueue();

        expect(authRepository.phoneMergeRefreshCalls, 2);
        expect(authRepository.phoneConfirmCalls, 0);
        expect(authRepository.phoneMergeRefreshPending, isFalse);

        final ready = bloc.state.maybeWhen(
          ready: (_, methods) => methods,
          orElse: () => null,
        );
        expect(ready?.phoneLinked, isTrue);
      },
    );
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

  group('phoneLink', () {
    test(
      'sendOtp success emits phoneLinkOtpSent then returns to ready',
      () async {
        final sent = <String>[];
        final sub = bloc.stream.listen((state) {
          state.maybeWhen(
            phoneLinkOtpSent: sent.add,
            orElse: () {},
          );
        });

        await startAndSettle();

        bloc.add(
          const AccountEditEvent.phoneLinkOtpRequested(
            phone: '  0500000001  ',
          ),
        );
        await pumpEventQueue();

        expect(authRepository.sendOtpPhones, ['0500000001']);
        expect(sent, ['0500000001']);
        expect(isReady(), isTrue);

        await sub.cancel();
      },
    );

    test('sendOtp failure emits phoneLinkError and stays ready', () async {
      authRepository.sendOtpResult = const Left(
        ServerFailure('تعذر إرسال رمز التحقق حاليًا. يرجى المحاولة بعد قليل.'),
      );

      final errors = <String>[];
      final sub = bloc.stream.listen((state) {
        state.maybeWhen(
          phoneLinkError: errors.add,
          orElse: () {},
        );
      });

      await startAndSettle();

      bloc.add(
        const AccountEditEvent.phoneLinkOtpRequested(phone: '0500000001'),
      );
      await pumpEventQueue();

      expect(errors, [
        'تعذر إرسال رمز التحقق حاليًا. يرجى المحاولة بعد قليل.',
      ]);
      expect(isReady(), isTrue);

      await sub.cancel();
    });

    test(
      'verify linked refreshes methods, profile and emits success',
      () async {
        authRepository.verifyResult = PhoneLinkLinked(_phoneLinkedMethods());

        await startAndSettle();

        bloc.add(
          const AccountEditEvent.phoneLinkVerifyRequested(
            phone: '0500000001',
            code: '123456',
          ),
        );
        await pumpEventQueue();

        expect(authRepository.verifyCalls, [
          (phone: '0500000001', code: '123456'),
        ]);
        expect(profileStore.refreshCalls, 1);

        final ready = bloc.state.maybeWhen(
          ready: (_, methods) => methods,
          orElse: () => null,
        );
        expect(ready?.phoneLinked, isTrue);
        expect(ready?.googleLinked, isTrue);
      },
    );

    test('alreadyLinkedToCurrentAccount is treated as success', () async {
      // المسار في المستودع يوحّد الحالتين في PhoneLinkLinked؛
      // هنا نتحقق أن bloc يتعامل مع النتيجة نفسها بنجاح.
      authRepository.verifyResult = PhoneLinkLinked(_phoneLinkedMethods());

      await startAndSettle();

      bloc.add(
        const AccountEditEvent.phoneLinkVerifyRequested(
          phone: '0500000001',
          code: '123456',
        ),
      );
      await pumpEventQueue();

      expect(isReady(), isTrue);

      final ready = bloc.state.maybeWhen(
        ready: (_, methods) => methods,
        orElse: () => null,
      );
      expect(ready?.phoneLinked, isTrue);
    });

    test(
      'mergeRequired emits confirmation details without confirming',
      () async {
        final details = _phoneMergeDetails();
        authRepository.verifyResult = PhoneLinkMergeConfirmationRequired(
          details,
        );

        final emitted = <PhoneMergeConfirmationDetails>[];
        final sub = bloc.stream.listen((state) {
          state.maybeWhen(
            phoneMergeConfirmationRequired: emitted.add,
            orElse: () {},
          );
        });

        await startAndSettle();

        bloc.add(
          const AccountEditEvent.phoneLinkVerifyRequested(
            phone: '0500000001',
            code: '123456',
          ),
        );
        await pumpEventQueue();

        expect(authRepository.phoneConfirmCalls, 0);
        expect(emitted, hasLength(1));
        expect(emitted.single, same(details));
        expect(
          bloc.state.maybeWhen(
            phoneMergeConfirmationRequired: (actual) =>
                identical(actual, details),
            orElse: () => false,
          ),
          isTrue,
        );

        await sub.cancel();
      },
    );

    test(
      'accepted merge confirmation completes and refreshes methods',
      () async {
        authRepository.verifyResult = PhoneLinkMergeConfirmationRequired(
          _phoneMergeDetails(),
        );
        authRepository.phoneConfirmResult = PhoneLinkMergeCompleted(
          _phoneLinkedMethods(),
        );

        await startAndSettle();

        bloc.add(
          const AccountEditEvent.phoneLinkVerifyRequested(
            phone: '0500000001',
            code: '123456',
          ),
        );
        await pumpEventQueue();

        bloc.add(const AccountEditEvent.phoneMergeConfirmationAccepted());
        await pumpEventQueue();

        expect(authRepository.phoneConfirmCalls, 1);
        expect(profileStore.refreshCalls, 1);

        final ready = bloc.state.maybeWhen(
          ready: (_, methods) => methods,
          orElse: () => null,
        );
        expect(ready?.phoneLinked, isTrue);
      },
    );

    test(
      'merge confirmation failure emits error and returns to ready',
      () async {
        authRepository.verifyResult = PhoneLinkMergeConfirmationRequired(
          _phoneMergeDetails(),
        );
        authRepository.phoneConfirmResult = const PhoneLinkFailed(
          AuthFailure('انتهت صلاحية طلب الدمج. ابدأ ربط رقم الهاتف من جديد.'),
        );

        final errors = <String>[];
        final sub = bloc.stream.listen((state) {
          state.maybeWhen(
            phoneLinkError: errors.add,
            orElse: () {},
          );
        });

        await startAndSettle();

        bloc.add(
          const AccountEditEvent.phoneLinkVerifyRequested(
            phone: '0500000001',
            code: '123456',
          ),
        );
        await pumpEventQueue();

        bloc.add(const AccountEditEvent.phoneMergeConfirmationAccepted());
        await pumpEventQueue();

        expect(authRepository.phoneConfirmCalls, 1);
        expect(errors, [
          'انتهت صلاحية طلب الدمج. ابدأ ربط رقم الهاتف من جديد.',
        ]);
        expect(isReady(), isTrue);

        await sub.cancel();
      },
    );

    test(
      'cancelled merge confirmation clears pending request without merging',
      () async {
        authRepository.verifyResult = PhoneLinkMergeConfirmationRequired(
          _phoneMergeDetails(),
        );

        final cancelled = <bool>[];
        final sub = bloc.stream.listen((state) {
          cancelled.add(
            state.maybeWhen(
              phoneLinkCancelled: () => true,
              orElse: () => false,
            ),
          );
        });

        await startAndSettle();

        bloc.add(
          const AccountEditEvent.phoneLinkVerifyRequested(
            phone: '0500000001',
            code: '123456',
          ),
        );
        await pumpEventQueue();

        bloc.add(const AccountEditEvent.phoneMergeConfirmationCancelled());
        await pumpEventQueue();

        expect(authRepository.phoneCancelCalls, 1);
        expect(authRepository.phoneConfirmCalls, 0);
        expect(cancelled, contains(true));
        expect(isReady(), isTrue);

        await sub.cancel();
      },
    );

    test('verify conflict failures emit phoneLinkError', () async {
      authRepository.verifyResult = const PhoneLinkFailed(
        AuthFailure(
          'رقم الهاتف مرتبط بحساب Google آخر، ولا يمكن دمجه مع حسابك.',
        ),
      );

      final errors = <String>[];
      final sub = bloc.stream.listen((state) {
        state.maybeWhen(
          phoneLinkError: errors.add,
          orElse: () {},
        );
      });

      await startAndSettle();

      bloc.add(
        const AccountEditEvent.phoneLinkVerifyRequested(
          phone: '0500000001',
          code: '123456',
        ),
      );
      await pumpEventQueue();

      expect(errors, [
        'رقم الهاتف مرتبط بحساب Google آخر، ولا يمكن دمجه مع حسابك.',
      ]);
      expect(isReady(), isTrue);

      await sub.cancel();
    });

    test(
      'overlapping verify calls are rejected while one is in progress',
      () async {
        authRepository.verifyGate = Completer();

        await startAndSettle();

        bloc.add(
          const AccountEditEvent.phoneLinkVerifyRequested(
            phone: '0500000001',
            code: '123456',
          ),
        );
        bloc.add(
          const AccountEditEvent.phoneLinkVerifyRequested(
            phone: '0500000001',
            code: '654321',
          ),
        );
        await pumpEventQueue();

        expect(authRepository.verifyCalls, hasLength(1));

        authRepository.verifyGate!.complete(
          PhoneLinkLinked(_phoneLinkedMethods()),
        );
        await pumpEventQueue();
        expect(isReady(), isTrue);
      },
    );

    test(
      'unverified merge completion refreshes methods without remerging',
      () async {
        authRepository.verifyResult = PhoneLinkMergeConfirmationRequired(
          _phoneMergeDetails(),
        );
        authRepository.phoneConfirmResult =
            const PhoneLinkMergeCompletedUnverified();
        authRepository.phoneMergeRefreshResult = _phoneLinkedMethods();

        await startAndSettle();

        bloc.add(
          const AccountEditEvent.phoneLinkVerifyRequested(
            phone: '0500000001',
            code: '123456',
          ),
        );
        await pumpEventQueue();

        bloc.add(const AccountEditEvent.phoneMergeConfirmationAccepted());
        await pumpEventQueue();

        expect(authRepository.phoneConfirmCalls, 1);
        expect(authRepository.phoneMergeRefreshCalls, 1);
        expect(profileStore.refreshCalls, 1);

        final ready = bloc.state.maybeWhen(
          ready: (_, methods) => methods,
          orElse: () => null,
        );
        expect(ready?.phoneLinked, isTrue);
        expect(ready?.googleLinked, isTrue);
      },
    );

    test(
      'unverified merge completion keeps phone linked in ready state',
      () async {
        authRepository.verifyResult = PhoneLinkMergeConfirmationRequired(
          _phoneMergeDetails(),
        );
        authRepository.phoneConfirmResult =
            const PhoneLinkMergeCompletedUnverified();
        authRepository.methodsResult = Right(
          _methods(phoneLinked: false, googleLinked: true),
        );
        // إعادة الجلب المتحقق تفشل: تبقى الحالة محلية متفائلة لأن
        // الخادم أكد الدمج — لا يعود الهاتف ليظهر غير مربوط.
        authRepository.phoneMergeRefreshResult = null;

        var unverifiedSeen = false;
        final sub = bloc.stream.listen((state) {
          unverifiedSeen =
              unverifiedSeen ||
              state.maybeWhen(
                phoneMergeCompletedUnverified: () => true,
                orElse: () => false,
              );
        });

        await startAndSettle();

        bloc.add(
          const AccountEditEvent.phoneLinkVerifyRequested(
            phone: '0500000001',
            code: '123456',
          ),
        );
        await pumpEventQueue();

        bloc.add(const AccountEditEvent.phoneMergeConfirmationAccepted());
        await pumpEventQueue();

        expect(unverifiedSeen, isTrue);
        expect(authRepository.phoneConfirmCalls, 1);
        expect(authRepository.phoneMergeRefreshCalls, 1);

        final ready = bloc.state.maybeWhen(
          ready: (_, methods) => methods,
          orElse: () => null,
        );
        expect(ready, isNotNull);
        expect(ready?.phoneLinked, isTrue);
        expect(ready?.googleLinked, isTrue);

        await sub.cancel();
      },
    );

    test(
      'unknown merge outcome resolves to completed when refresh verifies',
      () async {
        authRepository.verifyResult = PhoneLinkMergeConfirmationRequired(
          _phoneMergeDetails(),
        );
        authRepository.phoneConfirmResult = const PhoneLinkOutcomeUnknown();
        authRepository.phoneMergeRefreshResult = _phoneLinkedMethods();

        await startAndSettle();

        bloc.add(
          const AccountEditEvent.phoneLinkVerifyRequested(
            phone: '0500000001',
            code: '123456',
          ),
        );
        await pumpEventQueue();

        bloc.add(const AccountEditEvent.phoneMergeConfirmationAccepted());
        await pumpEventQueue();

        // الجلب المتحقق حسم أن الدمج تم؛ لا إعادة تنفيذ للدمج.
        expect(authRepository.phoneConfirmCalls, 1);
        expect(authRepository.phoneMergeRefreshCalls, 1);

        final ready = bloc.state.maybeWhen(
          ready: (_, methods) => methods,
          orElse: () => null,
        );
        expect(ready?.phoneLinked, isTrue);
      },
    );

    test(
      'unknown merge outcome emits neutral state without claiming failure',
      () async {
        authRepository.verifyResult = PhoneLinkMergeConfirmationRequired(
          _phoneMergeDetails(),
        );
        authRepository.phoneConfirmResult = const PhoneLinkOutcomeUnknown();

        var unknownSeen = false;
        var errorSeen = false;
        final sub = bloc.stream.listen((state) {
          unknownSeen =
              unknownSeen ||
              state.maybeWhen(
                phoneLinkOutcomeUnknown: () => true,
                orElse: () => false,
              );
          errorSeen =
              errorSeen ||
              state.maybeWhen(
                phoneLinkError: (_) => true,
                orElse: () => false,
              );
        });

        await startAndSettle();

        bloc.add(
          const AccountEditEvent.phoneLinkVerifyRequested(
            phone: '0500000001',
            code: '123456',
          ),
        );
        await pumpEventQueue();

        bloc.add(const AccountEditEvent.phoneMergeConfirmationAccepted());
        await pumpEventQueue();

        expect(unknownSeen, isTrue);
        expect(errorSeen, isFalse);
        expect(isReady(), isTrue);

        await sub.cancel();
      },
    );
  });
}
