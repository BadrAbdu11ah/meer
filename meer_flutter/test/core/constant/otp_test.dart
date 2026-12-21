import 'package:flutter_test/flutter_test.dart';
import 'package:meer_flutter/core/constant/otp.dart';

void main() {
  group('otpCodeLength', () {
    test('is the four digits used by the OTP provider', () {
      expect(otpCodeLength, 4);
    });
  });

  group('isValidOtpCode', () {
    test('accepts a four-digit numeric code', () {
      expect(isValidOtpCode('1234'), isTrue);
      expect(isValidOtpCode(' 1234 '), isTrue);
      expect(isValidOtpCode('0000'), isTrue);
    });

    test('rejects codes with the wrong length', () {
      expect(isValidOtpCode(''), isFalse);
      expect(isValidOtpCode('123'), isFalse);
      expect(isValidOtpCode('12345'), isFalse);
    });

    test('rejects non-numeric codes', () {
      expect(isValidOtpCode('abcd'), isFalse);
      expect(isValidOtpCode('123a'), isFalse);
      expect(isValidOtpCode('١٢٣٤'), isFalse);
    });
  });
}
