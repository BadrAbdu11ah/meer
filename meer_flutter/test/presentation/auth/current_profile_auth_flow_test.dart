import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';
import 'package:meer_flutter/presentation/auth/login/bloc/login_bloc.dart';
import 'package:meer_flutter/presentation/auth/verify_otp/bloc/verify_otp_bloc.dart';
import 'package:meer_flutter/repository/auth_repository.dart';
import 'package:meer_flutter/repository/seller_repository.dart';

void main() {
  late _AuthChanges authChanges;
  late CurrentUserProfileStore store;

  setUp(() {
    authChanges = _AuthChanges();
    store = CurrentUserProfileStore(
      _FakeSellerRepository(),
      authChanges,
      () => authChanges.isAuthenticated,
    );
  });

  tearDown(() {
    store.dispose();
    authChanges.dispose();
  });

  test('Google login stores the profile returned by authentication', () async {
    final profile = _profile(id: 51);
    final bloc = LoginBloc(
      _FakeAuthRepository(profile),
      store,
    );
    addTearDown(bloc.close);

    final authenticated = bloc.stream.firstWhere(
      (state) => state.maybeWhen(
        authenticated: (_) => true,
        orElse: () => false,
      ),
    );
    bloc.add(const LoginEvent.googleSignInRequested());
    await authenticated;

    expect(store.profile, same(profile));
    expect(store.profileId, 51);
  });

  test(
    'OTP verification stores the profile returned by authentication',
    () async {
      final profile = _profile(id: 52);
      final bloc = VerifyOtpBloc(
        _FakeAuthRepository(profile),
        store,
      );
      addTearDown(bloc.close);

      final authenticated = bloc.stream.firstWhere(
        (state) => state.maybeWhen(
          authenticated: (_) => true,
          orElse: () => false,
        ),
      );
      bloc.add(
        const VerifyOtpEvent.verifyOtpRequested(
          phone: '966501234567',
          code: '123456',
        ),
      );
      await authenticated;

      expect(store.profile, same(profile));
      expect(store.profileId, 52);
    },
  );
}

class _AuthChanges extends ChangeNotifier {
  bool isAuthenticated = true;
}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository(this.profile);

  final MeerUserProfile profile;

  @override
  Future<Either<Failure, MeerUserProfile>> signInWithGoogle() async {
    return Right(profile);
  }

  @override
  Future<Either<Failure, MeerUserProfile>> verifyOtp({
    required String phone,
    required String code,
  }) async {
    return Right(profile);
  }
}

class _FakeSellerRepository extends SellerRepository {}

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
