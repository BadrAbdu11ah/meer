import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';
import 'package:meer_flutter/repository/auth_repository.dart';

part 'verify_otp_state.dart';
part 'verify_otp_event.dart';
part 'verify_otp_bloc.freezed.dart';

class VerifyOtpBloc extends Bloc<VerifyOtpEvent, VerifyOtpState> {
  final AuthRepository authRepository;
  final CurrentUserProfileStore _currentUserProfileStore;
  final DateTime Function() _now;

  VerifyOtpBloc(
    this.authRepository,
    this._currentUserProfileStore, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(const VerifyOtpState.initial()) {
    on<VerifyOtpRequested>(_onVerifyOtpRequested);
    on<ResendOtpRequested>(_onResendOtpRequested);
  }

  Future<void> _onVerifyOtpRequested(
    VerifyOtpRequested event,
    Emitter<VerifyOtpState> emit,
  ) async {
    if (state.isSendingOtp || state is _Loading || state is _Authenticated) {
      return;
    }

    final codeSentAt = state.codeSentAt;

    emit(VerifyOtpState.loading(codeSentAt: codeSentAt));

    final result = await authRepository.verifyOtp(
      phone: event.phone,
      code: event.code,
    );

    result.fold(
      (failure) => emit(
        VerifyOtpState.error(
          failure.message,
          codeSentAt: codeSentAt,
        ),
      ),
      (userProfile) {
        _currentUserProfileStore.setProfile(userProfile);
        emit(VerifyOtpState.authenticated(userProfile));
      },
    );
  }

  Future<void> _onResendOtpRequested(
    ResendOtpRequested event,
    Emitter<VerifyOtpState> emit,
  ) async {
    final current = state;

    if (current.isSendingOtp ||
        current is _Loading ||
        current is _Authenticated) {
      return;
    }

    emit(
      VerifyOtpState.initial(
        codeSentAt: current.codeSentAt,
        isSendingOtp: true,
      ),
    );

    final result = await authRepository.sendOtp(phone: event.phone);

    final latest = state;
    if (latest is! _Initial || !latest.isSendingOtp) return;

    result.fold(
      (failure) => emit(
        VerifyOtpState.error(
          failure.message,
          codeSentAt: latest.codeSentAt,
        ),
      ),
      (_) => emit(
        VerifyOtpState.initial(codeSentAt: _now().toUtc()),
      ),
    );
  }
}
