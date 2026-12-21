import 'package:flutter_test/flutter_test.dart';
import 'package:meer_flutter/core/function/saudi_phone.dart';

void main() {
  group('isValidSaudiPhone', () {
    test('accepts local numbers starting with 5', () {
      expect(isValidSaudiPhone('501234567'), isTrue);
      expect(isValidSaudiPhone('512345678'), isTrue);
    });

    test('accepts the leading-zero local format', () {
      expect(isValidSaudiPhone('0501234567'), isTrue);
      expect(isValidSaudiPhone('0598765432'), isTrue);
    });

    test('accepts international formats with country code 966', () {
      expect(isValidSaudiPhone('+966501234567'), isTrue);
      expect(isValidSaudiPhone('966501234567'), isTrue);
      expect(isValidSaudiPhone('00966501234567'), isTrue);
    });

    test('accepts numbers with spaces, dashes and parentheses', () {
      expect(isValidSaudiPhone('050 123 4567'), isTrue);
      expect(isValidSaudiPhone('+966 50-123-4567'), isTrue);
      expect(isValidSaudiPhone('(050) 1234567'), isTrue);
      expect(isValidSaudiPhone('  0501234567  '), isTrue);
    });

    test('rejects empty and too-short numbers', () {
      expect(isValidSaudiPhone(''), isFalse);
      expect(isValidSaudiPhone('   '), isFalse);
      expect(isValidSaudiPhone('0'), isFalse);
      expect(isValidSaudiPhone('050123456'), isFalse);
    });

    test('rejects numbers not starting with 5 after normalization', () {
      expect(isValidSaudiPhone('0601234567'), isFalse);
      expect(isValidSaudiPhone('1501234567'), isFalse);
      expect(isValidSaudiPhone('+966601234567'), isFalse);
    });

    test('rejects numbers that are too long', () {
      expect(isValidSaudiPhone('05012345678'), isFalse);
      expect(isValidSaudiPhone('+9665012345678'), isFalse);
    });

    test('rejects non-numeric input', () {
      expect(isValidSaudiPhone('abc'), isFalse);
      expect(isValidSaudiPhone('050123456a'), isFalse);
      expect(isValidSaudiPhone('phone number'), isFalse);
    });

    test('preserves the existing repeated-prefix behavior', () {
      // سلوك قائم: مجموعة البادئات `(+)` تزيل 00966 ثم 0 متتاليتين.
      expect(isValidSaudiPhone('00966501234567'), isTrue);
      expect(isValidSaudiPhone('009660501234567'), isTrue);
      expect(isValidSaudiPhone('00966001234567'), isFalse);
    });
  });
}
