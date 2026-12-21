/// قواعد رموز التحقق (OTP) المشتركة بين شاشات المصادقة والتحقق من الهاتف.
const int otpCodeLength = 4;
const Duration otpResendCooldown = Duration(seconds: 60);

/// يتحقق من أن [code] رمز تحقق رقمي بالطول المتوقع.
bool isValidOtpCode(String code) {
  final value = code.trim();

  return value.length == otpCodeLength &&
      value.codeUnits.every((unit) => unit >= 0x30 && unit <= 0x39);
}
