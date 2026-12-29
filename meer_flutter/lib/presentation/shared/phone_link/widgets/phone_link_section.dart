import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_flutter/core/constant/otp.dart';
import 'package:meer_flutter/core/function/saudi_phone.dart';
import 'package:meer_flutter/presentation/shared/phone_link/bloc/phone_link_bloc.dart';
import 'package:meer_flutter/presentation/shared/widgets/otp_cooldown_button.dart';
import 'package:meer_flutter/repository/auth_repository.dart';

class PhoneLinkSection extends StatefulWidget {
  const PhoneLinkSection({
    super.key,
    this.isDisabled = false,
    this.showTitle = true,
  });

  /// لتعطيل عمليات ربط الهاتف أثناء إرسال الطلب أو حفظ بيانات أخرى.
  final bool isDisabled;

  /// يسمح بإخفاء العنوان عند وضع القسم داخل قسم أكبر.
  final bool showTitle;

  @override
  State<PhoneLinkSection> createState() => _PhoneLinkSectionState();
}

class _PhoneLinkSectionState extends State<PhoneLinkSection> {
  final _phoneController = TextEditingController();
  final _codeController = TextEditingController();

  bool _showForm = false;
  bool _mergeDialogOpen = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _resetForm() {
    _showForm = false;
    _phoneController.clear();
    _codeController.clear();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _sendOtp() {
    final phone = _phoneController.text.trim();

    if (!isValidSaudiPhone(phone)) {
      _showMessage('أدخل رقم جوال سعودي صحيحًا.');
      return;
    }

    FocusScope.of(context).unfocus();

    context.read<PhoneLinkBloc>().add(
      PhoneLinkOtpRequested(phone),
    );
  }

  void _verifyPhone() {
    final code = _codeController.text.trim();

    if (!isValidOtpCode(code)) {
      _showMessage(
        'أدخل رمز التحقق المكوّن من $otpCodeLength أرقام.',
      );
      return;
    }

    FocusScope.of(context).unfocus();

    context.read<PhoneLinkBloc>().add(
      PhoneLinkVerificationSubmitted(code),
    );
  }

  void _handleState(BuildContext context, PhoneLinkState state) {
    final notice = state.notice;

    if (notice != null) {
      switch (notice.type) {
        case PhoneLinkNoticeType.linked:
          _resetForm();
          _showMessage('تم ربط رقم الهاتف بنجاح.');

        case PhoneLinkNoticeType.mergeCompleted:
          _resetForm();
          _showMessage('تم دمج الحساب وربط رقم الهاتف بنجاح.');

        case PhoneLinkNoticeType.mergeCompletedUnverified:
          _resetForm();
          _showMessage(
            'تم الدمج وربط الهاتف، لكن تعذر تحديث بيانات الحساب الآن.',
          );

        case PhoneLinkNoticeType.outcomeUnknown:
          _resetForm();
          _showMessage(
            'تعذر التأكد من نتيجة الدمج. حدّث حالة الحساب قبل المحاولة مجددًا.',
          );

        case PhoneLinkNoticeType.cancelled:
          _resetForm();
          _showMessage('تم إلغاء دمج الحساب.');

        case PhoneLinkNoticeType.error:
          _showMessage(notice.message ?? 'حدث خطأ أثناء ربط الهاتف.');
      }

      context.read<PhoneLinkBloc>().add(
        const PhoneLinkNoticeDismissed(),
      );

      if (mounted) setState(() {});
    }

    if (state.phase == PhoneLinkPhase.awaitingMergeConfirmation &&
        state.mergeDetails != null &&
        !_mergeDialogOpen) {
      _mergeDialogOpen = true;
      unawaited(_confirmMerge(state.mergeDetails!));
    }
  }

  Future<void> _confirmMerge(
    PhoneMergeConfirmationDetails details,
  ) async {
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: true,
        builder: (dialogContext) => AlertDialog(
          title: const Text('تأكيد دمج الحسابين'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'رقم الهاتف الذي أدخلته مملوك لحساب آخر. '
                  'سيتم دمج الحساب التالي في حسابك الحالي:',
                ),
                const SizedBox(height: 12),
                Text(
                  details.secondaryDisplayName,
                  style: Theme.of(dialogContext).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  details.secondaryIsSeller ? 'حساب بائع' : 'حساب مستخدم',
                ),
                const SizedBox(height: 16),
                Text(
                  'ما الذي سيحدث بعد الدمج؟',
                  style: Theme.of(
                    dialogContext,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  '• سيُربط رقم الهاتف بحسابك الحالي (Google).',
                ),
                const SizedBox(height: 8),
                const Text(
                  '• ستُدمج بيانات الحساب الثانوي المتاحة في حسابك '
                  'وفق سياسة الدمج.',
                ),
                const SizedBox(height: 8),
                const Text('• سيُحذف الحساب الثانوي نهائيًا.'),
                const SizedBox(height: 16),
                Text(
                  'ستبقى جلستك الحالية فعالة، ولن تحتاج إلى '
                  'تسجيل الدخول مجددًا.',
                  style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(dialogContext).colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'طلب الدمج صالح لمدة خمس دقائق من وقت إنشائه.',
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('موافقة ودمج الحسابين'),
            ),
          ],
        ),
      );

      if (!mounted) return;

      context.read<PhoneLinkBloc>().add(
        confirmed == true
            ? const PhoneLinkMergeConfirmationAccepted()
            : const PhoneLinkMergeConfirmationCancelled(),
      );
    } finally {
      _mergeDialogOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocConsumer<PhoneLinkBloc, PhoneLinkState>(
      listenWhen: (previous, current) {
        return previous.phase != current.phase ||
            previous.notice != current.notice;
      },
      listener: _handleState,
      builder: (context, state) {
        final isBusy = state.isBusy || widget.isDisabled;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.showTitle) ...[
              Text(
                'رقم الهاتف',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
            ],

            if (state.phase == PhoneLinkPhase.initial ||
                state.phase == PhoneLinkPhase.loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (state.methods == null)
              _buildLoadError(context, isBusy)
            else if (state.isPhoneLinked)
              _buildLinkedPhone(context, state)
            else
              _buildUnlinkedPhone(
                context,
                state,
                isBusy: isBusy,
              ),
          ],
        );
      },
    );
  }

  Widget _buildLoadError(BuildContext context, bool isBusy) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'تعذر تحميل حالة ربط رقم الهاتف.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: isBusy
              ? null
              : () {
                  context.read<PhoneLinkBloc>().add(
                    const PhoneLinkStarted(),
                  );
                },
          icon: const Icon(Icons.refresh),
          label: const Text('إعادة المحاولة'),
        ),
      ],
    );
  }

  Widget _buildLinkedPhone(
    BuildContext context,
    PhoneLinkState state,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final phone = state.displayPhone;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(
          color: colors.primary.withValues(alpha: 0.35),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            Icons.verified,
            color: colors.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  phone.isEmpty ? 'رقم الهاتف مرتبط' : phone,
                  textDirection: TextDirection.ltr,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'تم توثيق رقم هاتفك بنجاح.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnlinkedPhone(
    BuildContext context,
    PhoneLinkState state, {
    required bool isBusy,
  }) {
    if (!_showForm && !state.isCodeSent) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: OutlinedButton.icon(
          onPressed: widget.isDisabled
              ? null
              : () => setState(() => _showForm = true),
          icon: const Icon(Icons.add_call),
          label: const Text('ربط رقم هاتف'),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _phoneController,
          enabled: !isBusy && !state.isCodeSent,
          keyboardType: TextInputType.phone,
          textDirection: TextDirection.ltr,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: 'رقم الهاتف',
            hintText: '05xxxxxxxx',
            helperText: 'أدخل رقم جوال سعودي يبدأ بـ 05',
            prefixIcon: Icon(Icons.phone_outlined),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        OtpCooldownButton(
          isSending: state.phase == PhoneLinkPhase.sendingOtp,
          isCodeSent: state.isCodeSent,
          codeSentAt: state.codeSentAt,
          now: DateTime.now,
          isDisabled: isBusy,
          onPressed: _sendOtp,
        ),
        if (state.isCodeSent) ...[
          const SizedBox(height: 16),
          TextField(
            controller: _codeController,
            enabled: !isBusy,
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
              onPressed: isBusy ? null : _verifyPhone,
              icon: state.phase == PhoneLinkPhase.verifyingOtp
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.verified_outlined),
              label: Text(
                state.phase == PhoneLinkPhase.verifyingOtp
                    ? 'جارٍ التحقق...'
                    : 'تأكيد ربط رقم الهاتف',
              ),
            ),
          ),
        ],
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(
            onPressed: isBusy
                ? null
                : () {
                    setState(_resetForm);
                  },
            child: const Text('إلغاء'),
          ),
        ),
      ],
    );
  }
}
