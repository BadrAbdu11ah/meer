import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:meer_flutter/core/constant/otp.dart';
import 'package:meer_flutter/core/function/saudi_phone.dart';
import 'package:meer_flutter/presentation/shared/widgets/otp_cooldown_button.dart';

class CheckoutPhoneSection extends StatelessWidget {
  final TextEditingController phoneController;
  final TextEditingController codeController;

  final bool isPhoneVerified;
  final bool isSendingPhoneCode;
  final bool isPhoneCodeSent;

  /// وقت آخر إرسال ناجح للرمز. كل قيمة جديدة تعيد بدء مهلة إعادة الإرسال.
  final DateTime? codeSentAt;

  final bool isVerifyingPhone;
  final bool isSubmitting;

  final VoidCallback onSendPhoneCode;
  final VoidCallback onVerifyPhone;

  /// مصدر الوقت الحالي، ويُستبدل في الاختبارات بساعة وهمية.
  final DateTime Function() now;

  const CheckoutPhoneSection({
    super.key,
    required this.phoneController,
    required this.codeController,
    required this.isPhoneVerified,
    required this.isSendingPhoneCode,
    required this.isPhoneCodeSent,
    required this.codeSentAt,
    required this.isVerifyingPhone,
    required this.isSubmitting,
    required this.onSendPhoneCode,
    required this.onVerifyPhone,
    this.now = DateTime.now,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'رقم التواصل',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: phoneController,
          enabled: !isSubmitting,
          readOnly: isPhoneVerified,
          keyboardType: TextInputType.phone,
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(
            hintText: '05xxxxxxxx',
            prefixIcon: const Icon(Icons.phone_outlined),
            border: const OutlineInputBorder(),
            suffixIcon: isPhoneVerified
                ? Icon(
                    Icons.verified,
                    color: colors.primary,
                  )
                : null,
          ),
          validator: (value) {
            if (isPhoneVerified) return null;

            if (value == null || value.trim().isEmpty) {
              return 'رقم الهاتف مطلوب.';
            }

            if (!isValidSaudiPhone(value)) {
              return 'أدخل رقم جوال سعودي صحيحًا.';
            }

            return 'يجب توثيق رقم الهاتف أولًا.';
          },
        ),

        if (isPhoneVerified) ...[
          const SizedBox(height: 8),
          Text(
            'تم توثيق رقم هاتفك بنجاح.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.primary,
            ),
          ),
        ] else ...[
          const SizedBox(height: 12),
          OtpCooldownButton(
            isSending: isSendingPhoneCode,
            isCodeSent: isPhoneCodeSent,
            codeSentAt: codeSentAt,
            now: now,
            isDisabled: isSubmitting || isVerifyingPhone,
            onPressed: onSendPhoneCode,
          ),
          if (isPhoneCodeSent) ...[
            const SizedBox(height: 16),
            TextFormField(
              controller: codeController,
              enabled: !isSubmitting && !isVerifyingPhone,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(otpCodeLength),
              ],
              decoration: const InputDecoration(
                labelText: 'رمز التحقق',
                hintText: 'أدخل الرمز الذي وصلك',
                prefixIcon: Icon(Icons.lock_outline),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: isSubmitting || isVerifyingPhone
                    ? null
                    : onVerifyPhone,
                icon: isVerifyingPhone
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.verified_outlined),
                label: Text(
                  isVerifyingPhone ? 'جارٍ التحقق...' : 'توثيق رقم الهاتف',
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}
