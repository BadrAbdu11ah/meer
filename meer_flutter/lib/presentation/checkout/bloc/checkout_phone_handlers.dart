part of 'checkout_bloc.dart';

extension CheckoutPhoneHandlers on CheckoutBloc {
  bool _isVerifiedSaudiPhone(String phone) {
    return RegExp(r'^9665\d{8}$').hasMatch(phone.trim());
  }

  Future<void> _onPhoneCodeRequested(
    CheckoutPhoneCodeRequested event,
    Emitter<CheckoutState> emit,
  ) async {
    final current = state;

    if (current is! CheckoutReady ||
        current.isSendingPhoneCode ||
        current.isVerifyingPhone) {
      return;
    }

    emit(
      current.copyWith(
        phone: event.phone.trim(),
        isSendingPhoneCode: true,
        isPhoneCodeSent: false,
        errorMessage: null,
      ),
    );

    final result = await _authRepository.sendOtp(
      phone: event.phone.trim(),
    );

    final latest = state;
    if (latest is! CheckoutReady) return;

    result.fold(
      (failure) {
        // الإرسال الفاشل لا يغيّر codeSentAt، فلا تبدأ المهلة ولا تُعاد.
        emit(
          latest.copyWith(
            isSendingPhoneCode: false,
            errorMessage: failure.message,
          ),
        );
      },
      (_) {
        emit(
          latest.copyWith(
            isSendingPhoneCode: false,
            isPhoneCodeSent: true,
            codeSentAt: _now().toUtc(),
            errorMessage: null,
          ),
        );
      },
    );
  }

  Future<void> _onPhoneVerificationSubmitted(
    CheckoutPhoneVerificationSubmitted event,
    Emitter<CheckoutState> emit,
  ) async {
    final current = state;

    if (current is! CheckoutReady ||
        !current.isPhoneCodeSent ||
        current.isVerifyingPhone) {
      return;
    }

    emit(
      current.copyWith(
        isVerifyingPhone: true,
        errorMessage: null,
      ),
    );

    final result = await _authRepository.linkVerifiedPhone(
      phone: event.phone.trim(),
      code: event.code.trim(),
    );

    final latest = state;
    if (latest is! CheckoutReady) return;

    result.fold(
      (failure) {
        emit(
          latest.copyWith(
            isVerifyingPhone: false,
            errorMessage: failure.message,
          ),
        );
      },
      (profile) {
        emit(
          latest.copyWith(
            phone: profile.phone,
            isPhoneVerified: _isVerifiedSaudiPhone(profile.phone),
            isPhoneCodeSent: false,
            codeSentAt: null,
            isVerifyingPhone: false,
            errorMessage: null,
          ),
        );
      },
    );
  }
}
