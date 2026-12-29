import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';
import 'package:meer_flutter/presentation/shared/phone_link/bloc/phone_link_bloc.dart';
import 'package:meer_flutter/repository/auth_repository.dart';

MeerUserProfile _profile({
  String phone = '966500000001',
}) {
  return MeerUserProfile(
    id: 7,
    fullName: 'مستخدم تجريبي',
    phone: phone,
    role: 'customer',
    createdAt: DateTime.utc(2026),
  );
}

LinkedAuthMethods _methods({
  bool phoneLinked = false,
  bool googleLinked = true,
}) {
  return LinkedAuthMethods(
    phoneLinked: phoneLinked,
    googleLinked: googleLinked,
  );
}

PhoneMergeConfirmationDetails _mergeDetails() {
  return PhoneMergeConfirmationDetails(
    secondaryDisplayName: 'حساب هاتف قديم',
    secondaryIsSeller: true,
    expiresAt: DateTime.utc(2026, 12, 27, 13),
  );
}

class _FakeAuthRepository extends Fake implements AuthRepository {
  Either<Failure, LinkedAuthMethods> methodsResult = Right(_methods());

  Either<Failure, bool> sendOtpResult = const Right(true);
  final sendOtpPhones = <String>[];

  PhoneLinkResult verifyResult = PhoneLinkLinked(
    _methods(phoneLinked: true),
  );
  final verifyCalls = <({String phone, String code})>[];

  PhoneLinkResult confirmResult = PhoneLinkMergeCompleted(
    _methods(phoneLinked: true),
  );
  var confirmCalls = 0;
  var cancelCalls = 0;

  LinkedAuthMethods? mergeRefreshResult;
  var mergeRefreshCalls = 0;
  var mergeRefreshPending = false;

  @override
  Future<Either<Failure, LinkedAuthMethods>> getLinkedAuthMethods() async {
    return methodsResult;
  }

  @override
  Future<Either<Failure, bool>> sendOtp({
    required String phone,
  }) async {
    sendOtpPhones.add(phone);
    return sendOtpResult;
  }

  @override
  Future<PhoneLinkResult> verifyPhoneLinkOtp({
    required String phone,
    required String code,
  }) async {
    verifyCalls.add((phone: phone, code: code));
    return verifyResult;
  }

  @override
  Future<PhoneLinkResult> confirmPhoneAccountMerge() async {
    confirmCalls++;
    return confirmResult;
  }

  @override
  void cancelPhoneAccountMerge() {
    cancelCalls++;
  }

  @override
  bool get phoneMergeAuthMethodsRefreshPending => mergeRefreshPending;

  @override
  Future<LinkedAuthMethods?> refreshPhoneMergeAuthMethods() async {
    mergeRefreshCalls++;

    final result = mergeRefreshResult;

    if (result != null) {
      mergeRefreshPending = false;
    }

    return result;
  }
}

class _FakeProfileStore extends Fake implements CurrentUserProfileStore {
  Either<Failure, MeerUserProfile> loadResult = Right(_profile());

  Either<Failure, MeerUserProfile> refreshResult = Right(_profile());

  MeerUserProfile? storedProfile;

  var loadCalls = 0;
  var refreshCalls = 0;

  @override
  MeerUserProfile? get profile => storedProfile;

  @override
  Future<Either<Failure, MeerUserProfile>> getOrLoadProfile() async {
    loadCalls++;

    return loadResult.fold(
      (failure) => Left<Failure, MeerUserProfile>(failure),
      (profile) {
        storedProfile = profile;
        return Right<Failure, MeerUserProfile>(profile);
      },
    );
  }

  @override
  Future<Either<Failure, MeerUserProfile>> refreshProfile() async {
    refreshCalls++;

    return refreshResult.fold(
      (failure) => Left<Failure, MeerUserProfile>(failure),
      (profile) {
        storedProfile = profile;
        return Right<Failure, MeerUserProfile>(profile);
      },
    );
  }
}

void main() {
  late _FakeAuthRepository authRepository;
  late _FakeProfileStore profileStore;
  late PhoneLinkBloc bloc;

  setUp(() {
    authRepository = _FakeAuthRepository();
    profileStore = _FakeProfileStore();

    bloc = PhoneLinkBloc(
      authRepository,
      profileStore,
      now: () => DateTime.utc(2026, 12, 28, 8),
    );
  });

  tearDown(() async {
    await bloc.close();
  });

  Future<void> start() async {
    bloc.add(const PhoneLinkStarted());
    await pumpEventQueue();
  }

  Future<void> sendOtp() async {
    bloc.add(const PhoneLinkOtpRequested('0500000001'));
    await pumpEventQueue();
  }

  Future<void> prepareForVerification() async {
    await start();
    await sendOtp();

    expect(bloc.state.isCodeSent, isTrue);
  }

  Future<void> requestMergeConfirmation() async {
    authRepository.verifyResult = PhoneLinkMergeConfirmationRequired(
      _mergeDetails(),
    );

    await prepareForVerification();

    bloc.add(const PhoneLinkVerificationSubmitted('123456'));
    await pumpEventQueue();

    expect(
      bloc.state.phase,
      PhoneLinkPhase.awaitingMergeConfirmation,
    );
  }

  group('started', () {
    test('loads profile and linked auth methods', () async {
      await start();

      expect(bloc.state.phase, PhoneLinkPhase.ready);
      expect(bloc.state.profile, isNotNull);
      expect(bloc.state.methods, isNotNull);
      expect(profileStore.loadCalls, 1);
    });

    test('does not treat a valid profile phone as linked by itself', () async {
      authRepository.methodsResult = Right(
        _methods(phoneLinked: false),
      );

      await start();

      expect(bloc.state.profile?.phone, '966500000001');
      expect(bloc.state.isPhoneLinked, isFalse);
    });

    test(
      'recovers a pending merge when the target phone is confirmed',
      () async {
        authRepository.methodsResult = Right(
          _methods(phoneLinked: false, googleLinked: true),
        );
        authRepository.mergeRefreshPending = true;
        authRepository.mergeRefreshResult = _methods(
          phoneLinked: true,
          googleLinked: true,
        );

        profileStore.refreshResult = Right(
          _profile(phone: '966500000001'),
        );

        await start();

        expect(authRepository.mergeRefreshCalls, 1);
        expect(profileStore.refreshCalls, 1);
        expect(bloc.state.isPhoneLinked, isTrue);
        expect(bloc.state.displayPhone, '966500000001');
      },
    );

    test('keeps the section usable when auth methods cannot load', () async {
      authRepository.methodsResult = const Left(
        ServerFailure('تعذر تحميل طرق تسجيل الدخول'),
      );

      await start();

      expect(bloc.state.phase, PhoneLinkPhase.ready);
      expect(bloc.state.isPhoneLinked, isFalse);
      expect(
        bloc.state.notice?.type,
        PhoneLinkNoticeType.error,
      );
    });
  });

  group('OTP', () {
    test('successful send stores phone and send time', () async {
      await start();
      await sendOtp();

      expect(authRepository.sendOtpPhones, ['0500000001']);
      expect(bloc.state.phase, PhoneLinkPhase.ready);
      expect(bloc.state.phone, '0500000001');
      expect(bloc.state.isCodeSent, isTrue);
      expect(
        bloc.state.codeSentAt,
        DateTime.utc(2026, 12, 28, 8),
      );
      expect(bloc.state.notice, isNull);
    });

    test('send failure returns to ready with an error', () async {
      authRepository.sendOtpResult = const Left(
        ServerFailure('تعذر إرسال رمز التحقق'),
      );

      await start();
      await sendOtp();

      expect(bloc.state.phase, PhoneLinkPhase.ready);
      expect(bloc.state.isCodeSent, isFalse);
      expect(bloc.state.notice?.type, PhoneLinkNoticeType.error);
      expect(bloc.state.notice?.message, 'تعذر إرسال رمز التحقق');
    });
  });

  group('verification', () {
    test('direct linking refreshes profile and auth methods', () async {
      authRepository.verifyResult = PhoneLinkLinked(
        _methods(phoneLinked: true, googleLinked: true),
      );

      profileStore.refreshResult = Right(
        _profile(phone: '966500000001'),
      );

      await prepareForVerification();

      bloc.add(const PhoneLinkVerificationSubmitted('123456'));
      await pumpEventQueue();

      expect(authRepository.verifyCalls, [
        (phone: '0500000001', code: '123456'),
      ]);

      expect(profileStore.refreshCalls, 1);
      expect(bloc.state.phase, PhoneLinkPhase.ready);
      expect(bloc.state.isPhoneLinked, isTrue);
      expect(bloc.state.displayPhone, '966500000001');
      expect(bloc.state.notice?.type, PhoneLinkNoticeType.linked);
      expect(bloc.state.isCodeSent, isFalse);
    });

    test('keeps confirmed link when profile refresh fails', () async {
      authRepository.verifyResult = PhoneLinkLinked(
        _methods(phoneLinked: true),
      );

      profileStore.refreshResult = const Left(
        ServerFailure('تعذر تحديث الملف الشخصي'),
      );

      await prepareForVerification();

      bloc.add(const PhoneLinkVerificationSubmitted('123456'));
      await pumpEventQueue();

      expect(bloc.state.isPhoneLinked, isTrue);
      expect(bloc.state.displayPhone, '966500000001');
      expect(bloc.state.notice?.type, PhoneLinkNoticeType.linked);
    });

    test(
      'does not adopt a different phone from the refreshed profile',
      () async {
        authRepository.verifyResult = PhoneLinkLinked(
          _methods(phoneLinked: true),
        );

        profileStore.refreshResult = Right(
          _profile(phone: '966500000002'),
        );

        await prepareForVerification();

        bloc.add(const PhoneLinkVerificationSubmitted('123456'));
        await pumpEventQueue();

        expect(bloc.state.isPhoneLinked, isTrue);
        expect(bloc.state.displayPhone, '966500000001');
        expect(bloc.state.notice?.type, PhoneLinkNoticeType.linked);
      },
    );

    test('verification failure keeps the OTP form available', () async {
      authRepository.verifyResult = const PhoneLinkFailed(
        ServerFailure('رمز التحقق غير صحيح'),
      );

      await prepareForVerification();

      bloc.add(const PhoneLinkVerificationSubmitted('000000'));
      await pumpEventQueue();

      expect(bloc.state.phase, PhoneLinkPhase.ready);
      expect(bloc.state.isPhoneLinked, isFalse);
      expect(bloc.state.isCodeSent, isTrue);
      expect(bloc.state.notice?.type, PhoneLinkNoticeType.error);
      expect(bloc.state.notice?.message, 'رمز التحقق غير صحيح');
    });

    test('merge conflict waits for explicit user confirmation', () async {
      await requestMergeConfirmation();

      expect(
        bloc.state.mergeDetails?.secondaryDisplayName,
        'حساب هاتف قديم',
      );
      expect(bloc.state.mergeDetails?.secondaryIsSeller, isTrue);
      expect(authRepository.confirmCalls, 0);
      expect(authRepository.cancelCalls, 0);
    });
  });

  group('merge confirmation', () {
    test('cancel clears pending merge without confirming it', () async {
      await requestMergeConfirmation();

      bloc.add(const PhoneLinkMergeConfirmationCancelled());
      await pumpEventQueue();

      expect(authRepository.cancelCalls, 1);
      expect(authRepository.confirmCalls, 0);
      expect(bloc.state.phase, PhoneLinkPhase.ready);
      expect(bloc.state.mergeDetails, isNull);
      expect(bloc.state.notice?.type, PhoneLinkNoticeType.cancelled);
    });

    test('successful confirmation publishes linked state', () async {
      authRepository.confirmResult = PhoneLinkMergeCompleted(
        _methods(phoneLinked: true, googleLinked: true),
      );

      profileStore.refreshResult = Right(
        _profile(phone: '966500000001'),
      );

      await requestMergeConfirmation();

      bloc.add(const PhoneLinkMergeConfirmationAccepted());
      await pumpEventQueue();

      expect(authRepository.confirmCalls, 1);
      expect(profileStore.refreshCalls, 1);
      expect(bloc.state.phase, PhoneLinkPhase.ready);
      expect(bloc.state.isPhoneLinked, isTrue);
      expect(bloc.state.displayPhone, '966500000001');
      expect(
        bloc.state.notice?.type,
        PhoneLinkNoticeType.mergeCompleted,
      );
    });

    test(
      'confirmed merge remains successful when refresh is unavailable',
      () async {
        authRepository.confirmResult =
            const PhoneLinkMergeCompletedUnverified();

        authRepository.mergeRefreshResult = null;

        profileStore.refreshResult = const Left(
          ServerFailure('تعذر تحديث الملف الشخصي'),
        );

        await requestMergeConfirmation();

        bloc.add(const PhoneLinkMergeConfirmationAccepted());
        await pumpEventQueue();

        expect(authRepository.confirmCalls, 1);
        expect(authRepository.mergeRefreshCalls, 1);
        expect(bloc.state.phase, PhoneLinkPhase.ready);
        expect(bloc.state.isPhoneLinked, isTrue);
        expect(bloc.state.displayPhone, '966500000001');
        expect(
          bloc.state.notice?.type,
          PhoneLinkNoticeType.mergeCompletedUnverified,
        );
      },
    );

    test('unknown merge outcome is not reported as success', () async {
      authRepository.confirmResult = const PhoneLinkOutcomeUnknown();
      authRepository.mergeRefreshResult = null;

      await requestMergeConfirmation();

      bloc.add(const PhoneLinkMergeConfirmationAccepted());
      await pumpEventQueue();

      expect(bloc.state.phase, PhoneLinkPhase.ready);
      expect(bloc.state.isPhoneLinked, isFalse);
      expect(
        bloc.state.notice?.type,
        PhoneLinkNoticeType.outcomeUnknown,
      );
    });

    test('unknown outcome becomes success after verified recovery', () async {
      authRepository.confirmResult = const PhoneLinkOutcomeUnknown();
      authRepository.mergeRefreshResult = _methods(
        phoneLinked: true,
        googleLinked: true,
      );

      profileStore.refreshResult = Right(
        _profile(phone: '966500000001'),
      );

      await requestMergeConfirmation();

      bloc.add(const PhoneLinkMergeConfirmationAccepted());
      await pumpEventQueue();

      expect(authRepository.mergeRefreshCalls, 1);
      expect(bloc.state.isPhoneLinked, isTrue);
      expect(bloc.state.displayPhone, '966500000001');
      expect(
        bloc.state.notice?.type,
        PhoneLinkNoticeType.mergeCompleted,
      );
    });

    test('confirmation failure returns to ready with an error', () async {
      authRepository.confirmResult = const PhoneLinkFailed(
        ServerFailure('تعذر إتمام الدمج'),
      );

      await requestMergeConfirmation();

      bloc.add(const PhoneLinkMergeConfirmationAccepted());
      await pumpEventQueue();

      expect(bloc.state.phase, PhoneLinkPhase.ready);
      expect(bloc.state.mergeDetails, isNull);
      expect(bloc.state.notice?.type, PhoneLinkNoticeType.error);
      expect(bloc.state.notice?.message, 'تعذر إتمام الدمج');
    });
  });

  group('operation guards', () {
    test(
      'does not send another OTP while merge confirmation is pending',
      () async {
        await requestMergeConfirmation();

        bloc.add(
          const PhoneLinkOtpRequested('0500000002'),
        );
        await pumpEventQueue();

        expect(authRepository.sendOtpPhones, ['0500000001']);
        expect(
          bloc.state.phase,
          PhoneLinkPhase.awaitingMergeConfirmation,
        );
      },
    );

    test(
      'does not verify another code while merge confirmation is pending',
      () async {
        await requestMergeConfirmation();

        bloc.add(
          const PhoneLinkVerificationSubmitted('654321'),
        );
        await pumpEventQueue();

        expect(authRepository.verifyCalls, [
          (phone: '0500000001', code: '123456'),
        ]);
        expect(
          bloc.state.phase,
          PhoneLinkPhase.awaitingMergeConfirmation,
        );
      },
    );
  });
}
