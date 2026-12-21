import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meer_flutter/core/constant/otp.dart';
import 'package:meer_flutter/presentation/auth/verify_otp/view/verify_otp_view.dart';
import 'package:pinput/pinput.dart';

const _cooldownLabel = 'إعادة الإرسال بعد 60 ث';
const _resendLabel = 'إعادة إرسال رمز التحقق';
const _sendingLabel = 'جارٍ إرسال الرمز...';

String _cooldownLabelFor(int seconds) => 'إعادة الإرسال بعد $seconds ث';

void main() {
  const oneSecond = Duration(seconds: 1);

  int resendPresses = 0;

  Future<void> pumpView(
    WidgetTester tester, {
    required DateTime codeSentAt,
    bool isSendingOtp = false,
    bool isLoading = false,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => VerifyOtpView(
              phone: '500000000',
              isLoading: isLoading,
              isSendingOtp: isSendingOtp,
              codeSentAt: codeSentAt,
              onResendOtp: () => resendPresses++,
              now: () => tester.binding.clock.now(),
              colors: Theme.of(context).colorScheme,
            ),
          ),
        ),
      ),
    );
  }

  OutlinedButton sendButton(WidgetTester tester) =>
      tester.widget<OutlinedButton>(find.bySubtype<OutlinedButton>());

  bool isEnabled(WidgetTester tester) => sendButton(tester).onPressed != null;

  setUp(() => resendPresses = 0);

  testWidgets(
    'when the OTP screen opens after sending then resend is disabled for '
    'the 60 second cooldown',
    (tester) async {
      final sentAt = tester.binding.clock.now().toUtc();
      await pumpView(tester, codeSentAt: sentAt);

      expect(find.text(_cooldownLabel), findsOneWidget);
      expect(isEnabled(tester), isFalse);

      await tester.tap(find.text(_cooldownLabel));
      expect(resendPresses, 0);

      await tester.pump(const Duration(seconds: 60));
    },
  );

  testWidgets('when the cooldown runs then the remaining time updates', (
    tester,
  ) async {
    final sentAt = tester.binding.clock.now().toUtc();
    await pumpView(tester, codeSentAt: sentAt);

    await tester.pump(oneSecond);
    expect(find.text(_cooldownLabelFor(59)), findsOneWidget);
    expect(isEnabled(tester), isFalse);

    await tester.pump(oneSecond);
    expect(find.text(_cooldownLabelFor(58)), findsOneWidget);

    await tester.pump(const Duration(seconds: 58));
  });

  testWidgets(
    'when the cooldown ends then resend is available and a successful resend '
    'restarts it',
    (tester) async {
      final sentAt = tester.binding.clock.now().toUtc();
      await pumpView(tester, codeSentAt: sentAt);

      await tester.pump(const Duration(seconds: 59));
      expect(find.text(_cooldownLabelFor(1)), findsOneWidget);
      expect(isEnabled(tester), isFalse);

      await tester.pump(oneSecond);
      expect(find.text(_resendLabel), findsOneWidget);
      expect(isEnabled(tester), isTrue);

      await tester.tap(find.text(_resendLabel));
      expect(resendPresses, 1);

      final resentAt = tester.binding.clock.now().toUtc();
      await pumpView(tester, codeSentAt: resentAt);

      expect(find.text(_cooldownLabel), findsOneWidget);
      expect(isEnabled(tester), isFalse);

      await tester.pump(const Duration(seconds: 60));
      expect(find.text(_resendLabel), findsOneWidget);
    },
  );

  testWidgets(
    'when a resend fails then the previous send time keeps the button '
    'available',
    (tester) async {
      final sentAt = tester.binding.clock.now().toUtc();
      await pumpView(tester, codeSentAt: sentAt);
      await tester.pump(const Duration(seconds: 60));
      expect(isEnabled(tester), isTrue);

      await tester.tap(find.text(_resendLabel));
      expect(resendPresses, 1);

      await pumpView(
        tester,
        codeSentAt: sentAt,
        isSendingOtp: true,
      );
      expect(find.text(_sendingLabel), findsOneWidget);
      expect(isEnabled(tester), isFalse);

      await pumpView(tester, codeSentAt: sentAt);
      expect(find.text(_resendLabel), findsOneWidget);
      expect(isEnabled(tester), isTrue);
    },
  );

  testWidgets('when the view is disposed then its timer is cancelled', (
    tester,
  ) async {
    final sentAt = tester.binding.clock.now().toUtc();
    await pumpView(tester, codeSentAt: sentAt);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text(_cooldownLabelFor(55)), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 120));

    expect(tester.takeException(), isNull);
  });

  testWidgets('OTP input uses the shared length and digit constraints', (
    tester,
  ) async {
    await pumpView(
      tester,
      codeSentAt: DateTime.utc(2000),
    );

    final pinInput = tester.widget<Pinput>(find.byType(Pinput));

    expect(pinInput.length, otpCodeLength);
    expect(pinInput.keyboardType, TextInputType.number);
    expect(
      pinInput.inputFormatters.whereType<FilteringTextInputFormatter>(),
      isNotEmpty,
    );
    expect(pinInput.enabled, isTrue);
  });

  testWidgets('OTP input is disabled while resending', (tester) async {
    await pumpView(
      tester,
      codeSentAt: DateTime.utc(2000),
      isSendingOtp: true,
    );

    final pinInput = tester.widget<Pinput>(find.byType(Pinput));

    expect(pinInput.enabled, isFalse);
    expect(find.text(_sendingLabel), findsOneWidget);
  });
}
