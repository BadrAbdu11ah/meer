class VerifyOtpRouteArguments {
  const VerifyOtpRouteArguments({
    required this.phone,
    required this.codeSentAt,
  });

  final String phone;
  final DateTime codeSentAt;
}
