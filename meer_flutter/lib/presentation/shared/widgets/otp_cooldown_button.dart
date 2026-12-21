import 'dart:async';

import 'package:flutter/material.dart';
import 'package:meer_flutter/core/constant/otp.dart';

/// زر إرسال رمز التحقق مع مهلة قبل السماح بإعادة الإرسال.
///
/// المهلة للعرض فقط وليست حماية: الخادم هو من يقرر قبول الطلب، وقد يرفضه
/// بعد انتهاء المهلة أيضًا (حدود الرقم والعنوان والحد العام).
class OtpCooldownButton extends StatefulWidget {
  const OtpCooldownButton({
    super.key,
    required this.isSending,
    required this.isCodeSent,
    required this.codeSentAt,
    required this.now,
    required this.isDisabled,
    required this.onPressed,
  });

  final bool isSending;
  final bool isCodeSent;
  final DateTime? codeSentAt;
  final DateTime Function() now;
  final bool isDisabled;
  final VoidCallback onPressed;

  @override
  State<OtpCooldownButton> createState() => _OtpCooldownButtonState();
}

class _OtpCooldownButtonState extends State<OtpCooldownButton> {
  Timer? _timer;
  int _secondsLeft = 0;

  @override
  void initState() {
    super.initState();
    _restartCooldown();
  }

  @override
  void didUpdateWidget(covariant OtpCooldownButton oldWidget) {
    super.didUpdateWidget(oldWidget);

    // كل إرسال ناجح يحمل وقتًا جديدًا، فتبدأ المهلة من جديد. إعادة البناء
    // لأي سبب آخر لا تغيّر الوقت، فلا تؤثر على العدّ.
    if (widget.codeSentAt != oldWidget.codeSentAt) {
      _restartCooldown();
    }
  }

  /// الثواني المتبقية محسوبة من وقت الإرسال الفعلي، لا من عدّاد محلي، حتى
  /// يبقى العدّ صحيحًا لو أُعيد إنشاء الزر أو تأخر المؤقت.
  int _remainingSeconds() {
    final sentAt = widget.codeSentAt;

    if (sentAt == null) return 0;

    final remaining = sentAt.add(otpResendCooldown).difference(widget.now());

    if (remaining <= Duration.zero) return 0;

    final seconds = (remaining.inMilliseconds / 1000).ceil();

    // لا تتجاوز المهلة مدتها حتى لو تغيّرت ساعة الجهاز.
    return seconds > otpResendCooldown.inSeconds
        ? otpResendCooldown.inSeconds
        : seconds;
  }

  void _restartCooldown() {
    _timer?.cancel();
    _timer = null;
    _secondsLeft = _remainingSeconds();

    if (_secondsLeft == 0) return;

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final secondsLeft = _remainingSeconds();

      if (secondsLeft == 0) {
        timer.cancel();
        _timer = null;
      }

      if (!mounted) return;

      if (secondsLeft != _secondsLeft) {
        setState(() => _secondsLeft = secondsLeft);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCoolingDown = _secondsLeft > 0;

    final label = widget.isSending
        ? 'جارٍ إرسال الرمز...'
        : isCoolingDown
        ? 'إعادة الإرسال بعد $_secondsLeft ث'
        : widget.isCodeSent
        ? 'إعادة إرسال رمز التحقق'
        : 'إرسال رمز التحقق';

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: widget.isDisabled || widget.isSending || isCoolingDown
            ? null
            : widget.onPressed,
        icon: widget.isSending
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.sms_outlined),
        label: Text(label),
      ),
    );
  }
}
