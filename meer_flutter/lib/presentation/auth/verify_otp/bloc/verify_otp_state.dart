part of 'verify_otp_bloc.dart';

@freezed
class VerifyOtpState with _$VerifyOtpState {
  const factory VerifyOtpState.initial({
    DateTime? codeSentAt,
    @Default(false) bool isSendingOtp,
  }) = _Initial;

  const factory VerifyOtpState.loading({
    DateTime? codeSentAt,
    @Default(false) bool isSendingOtp,
  }) = _Loading;

  const factory VerifyOtpState.authenticated(MeerUserProfile userProfile) =
      _Authenticated;

  const factory VerifyOtpState.error(
    String message, {
    DateTime? codeSentAt,
    @Default(false) bool isSendingOtp,
  }) = _Error;
}

extension VerifyOtpStateX on VerifyOtpState {
  DateTime? get codeSentAt => mapOrNull(
    initial: (state) => state.codeSentAt,
    loading: (state) => state.codeSentAt,
    error: (state) => state.codeSentAt,
  );

  bool get isSendingOtp =>
      mapOrNull(
        initial: (state) => state.isSendingOtp,
        loading: (state) => state.isSendingOtp,
        error: (state) => state.isSendingOtp,
      ) ??
      false;
}
