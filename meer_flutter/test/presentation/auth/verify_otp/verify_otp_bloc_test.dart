import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';
import 'package:meer_flutter/presentation/auth/verify_otp/bloc/verify_otp_bloc.dart';
import 'package:meer_flutter/repository/auth_repository.dart';
import 'package:meer_flutter/repository/seller_repository.dart';

void main() {
  const phone = '0501234567';

  late _FakeAuthRepository authRepository;
  late CurrentUserProfileStore profileStore;
  late _AuthChanges authChanges;
  late DateTime now;
  late VerifyOtpBloc bloc;

  setUp(() {
    authRepository = _FakeAuthRepository();
    authChanges = _AuthChanges();
    profileStore = CurrentUserProfileStore(
      _FakeSellerRepository(),
      authChanges,
      () => authChanges.isAuthenticated,
    );
    now = DateTime.utc(2026, 1, 1, 12);
    bloc = VerifyOtpBloc(
      authRepository,
      profileStore,
      now: () => now,
    );
  });

  tearDown(() async {
    await bloc.close();
    profileStore.dispose();
    authChanges.dispose();
  });

  Future<List<VerifyOtpState>> dispatch(VerifyOtpEvent event) async {
    final states = <VerifyOtpState>[];
    final subscription = bloc.stream.listen(states.add);

    bloc.add(event);
    await pumpEventQueue();
    await subscription.cancel();

    return states;
  }

  test('when resend succeeds then the send time is recorded', () async {
    final states = await dispatch(
      const VerifyOtpEvent.resendOtpRequested(phone: phone),
    );

    expect(authRepository.sentPhones, [phone]);
    expect(states.any((state) => state.isSendingOtp), isTrue);
    expect(bloc.state.codeSentAt, now);
    expect(bloc.state.isSendingOtp, isFalse);
  });

  test('when a second resend succeeds then the send time changes', () async {
    await dispatch(const VerifyOtpEvent.resendOtpRequested(phone: phone));
    final firstSentAt = bloc.state.codeSentAt;

    now = now.add(const Duration(seconds: 61));
    await dispatch(const VerifyOtpEvent.resendOtpRequested(phone: phone));

    expect(authRepository.sendCalls, 2);
    expect(bloc.state.codeSentAt, now);
    expect(bloc.state.codeSentAt, isNot(firstSentAt));
  });

  test(
    'when resend fails then the previous send time is kept',
    () async {
      await dispatch(const VerifyOtpEvent.resendOtpRequested(phone: phone));
      final firstSentAt = bloc.state.codeSentAt;

      now = now.add(const Duration(seconds: 61));
      authRepository.sendResult = const Left(
        AuthFailure('تعذر إرسال رمز التحقق حاليًا. يرجى المحاولة بعد قليل.'),
      );

      await dispatch(const VerifyOtpEvent.resendOtpRequested(phone: phone));

      expect(bloc.state.codeSentAt, firstSentAt);
      expect(bloc.state.isSendingOtp, isFalse);
      expect(
        bloc.state.mapOrNull(error: (state) => state.message),
        'تعذر إرسال رمز التحقق حاليًا. يرجى المحاولة بعد قليل.',
      );
    },
  );

  test(
    'when a resend is already in progress then duplicates are ignored',
    () async {
      final gate = Completer<Either<Failure, bool>>();
      authRepository.sendFuture = gate.future;

      bloc.add(const VerifyOtpEvent.resendOtpRequested(phone: phone));
      await pumpEventQueue();
      bloc.add(const VerifyOtpEvent.resendOtpRequested(phone: phone));
      await pumpEventQueue();

      expect(authRepository.sendCalls, 1);

      gate.complete(const Right(true));
      await pumpEventQueue();

      expect(bloc.state.codeSentAt, now);
    },
  );

  test('when verification is in progress then resend is ignored', () async {
    final gate = Completer<Either<Failure, MeerUserProfile>>();
    authRepository.verifyFuture = gate.future;

    bloc.add(
      const VerifyOtpEvent.verifyOtpRequested(
        phone: phone,
        code: '1234',
      ),
    );
    await pumpEventQueue();

    expect(bloc.state.mapOrNull(loading: (_) => true), isTrue);

    bloc.add(const VerifyOtpEvent.resendOtpRequested(phone: phone));
    await pumpEventQueue();

    expect(authRepository.sendCalls, 0);

    gate.complete(const Left(AuthFailure('رمز غير صحيح')));
    await pumpEventQueue();
  });

  test(
    'when verification is already in progress then a duplicate verify is '
    'ignored',
    () async {
      final gate = Completer<Either<Failure, MeerUserProfile>>();
      authRepository.verifyFuture = gate.future;

      bloc.add(
        const VerifyOtpEvent.verifyOtpRequested(
          phone: phone,
          code: '1234',
        ),
      );
      await pumpEventQueue();

      expect(bloc.state.mapOrNull(loading: (_) => true), isTrue);

      bloc.add(
        const VerifyOtpEvent.verifyOtpRequested(
          phone: phone,
          code: '4321',
        ),
      );
      await pumpEventQueue();

      expect(authRepository.verifyCalls, 1);

      gate.complete(const Left(AuthFailure('رمز غير صحيح')));
      await pumpEventQueue();

      expect(
        bloc.state.mapOrNull(error: (state) => state.message),
        'رمز غير صحيح',
      );
    },
  );

  test('when resend is in progress then verification is ignored', () async {
    final gate = Completer<Either<Failure, bool>>();
    authRepository.sendFuture = gate.future;

    bloc.add(const VerifyOtpEvent.resendOtpRequested(phone: phone));
    await pumpEventQueue();

    expect(bloc.state.isSendingOtp, isTrue);

    bloc.add(
      const VerifyOtpEvent.verifyOtpRequested(
        phone: phone,
        code: '1234',
      ),
    );
    await pumpEventQueue();

    expect(authRepository.verifyCalls, 0);

    gate.complete(const Right(true));
    await pumpEventQueue();

    expect(bloc.state.isSendingOtp, isFalse);
    expect(bloc.state.codeSentAt, now);
  });
}

class _AuthChanges extends ChangeNotifier {
  bool isAuthenticated = true;
}

class _FakeAuthRepository extends AuthRepository {
  Either<Failure, bool> sendResult = const Right(true);
  Future<Either<Failure, bool>>? sendFuture;

  Future<Either<Failure, MeerUserProfile>>? verifyFuture;

  int sendCalls = 0;
  int verifyCalls = 0;
  final sentPhones = <String>[];

  @override
  Future<Either<Failure, bool>> sendOtp({required String phone}) async {
    sendCalls++;
    sentPhones.add(phone);

    return sendFuture ?? sendResult;
  }

  @override
  Future<Either<Failure, MeerUserProfile>> verifyOtp({
    required String phone,
    required String code,
  }) async {
    verifyCalls++;

    return verifyFuture!;
  }
}

class _FakeSellerRepository extends SellerRepository {}
