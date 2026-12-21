import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_flutter/core/constant/otp.dart';
import 'package:meer_flutter/presentation/auth/verify_otp/bloc/verify_otp_bloc.dart';
import 'package:meer_flutter/presentation/shared/widgets/otp_cooldown_button.dart';
import 'package:pinput/pinput.dart';

class VerifyOtpView extends StatelessWidget {
  final bool isLoading;
  final bool isSendingOtp;
  final String phone;
  final DateTime codeSentAt;
  final VoidCallback onResendOtp;
  final DateTime Function() now;
  final ColorScheme colors;

  const VerifyOtpView({
    super.key,
    required this.isLoading,
    required this.isSendingOtp,
    required this.phone,
    required this.codeSentAt,
    required this.onResendOtp,
    required this.now,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "قم بادخال الرمز الذي تم ارساله",
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  "0$phone",
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Pinput(
                    keyboardType: TextInputType.number,
                    length: otpCodeLength,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    enabled: !isLoading && !isSendingOtp,
                    showCursor: true, // إظهار المؤشر
                    autofocus: true, // تفعيل التركيز التلقائي على الخانة الأولى
                    onCompleted: (pin) {
                      // 1. استدعاء دالة التحقق عند اكتمال الإدخال
                      context.read<VerifyOtpBloc>().add(
                        VerifyOtpRequested(phone: phone, code: pin),
                      );
                    },
                    defaultPinTheme: PinTheme(
                      width: 56, // العرض
                      height: 56, // الطول
                      textStyle: TextStyle(
                        color: colors.onSurface,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ), // تنسيق النص
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(10), // الاستدارة
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                OtpCooldownButton(
                  isSending: isSendingOtp,
                  isCodeSent: true,
                  codeSentAt: codeSentAt,
                  now: now,
                  isDisabled: isLoading,
                  onPressed: onResendOtp,
                ),
              ],
            ),
          ),
        ),
        if (isLoading) ...[
          const ModalBarrier(
            dismissible: false,
            color: Colors.black26,
          ),
          Center(
            child: SizedBox(
              height: 36,
              width: 36,
              child: CircularProgressIndicator(
                color: colors.primary,
                strokeWidth: 3,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
