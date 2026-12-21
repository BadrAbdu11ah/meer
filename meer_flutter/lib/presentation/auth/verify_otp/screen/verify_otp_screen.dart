import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_flutter/core/constant/app_route.dart';
import 'package:meer_flutter/presentation/auth/verify_otp/bloc/verify_otp_bloc.dart';
import 'package:meer_flutter/presentation/auth/verify_otp/view/verify_otp_view.dart';

class VerifyOtpScreen extends StatelessWidget {
  final String phone;
  final DateTime codeSentAt;
  final DateTime Function() now;

  const VerifyOtpScreen({
    super.key,
    required this.phone,
    required this.codeSentAt,
    this.now = DateTime.now,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: BlocConsumer<VerifyOtpBloc, VerifyOtpState>(
        listener: (context, state) {
          state.whenOrNull(
            error: (errorMessage, _, _) =>
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      errorMessage,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colors.onErrorContainer,
                      ),
                    ),
                    backgroundColor: colors.errorContainer,
                    duration: const Duration(seconds: 4),
                  ),
                ),
            authenticated: (userProfile) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'أهلاً بك في تطبيق مير',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  backgroundColor: colors.primaryContainer,
                ),
              );
              Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoute.mainScreen,
                (route) => false,
              );
            },
          );
        },
        builder: (context, state) {
          final isLoading =
              state.mapOrNull(
                loading: (_) => true,
              ) ??
              false;

          return VerifyOtpView(
            phone: phone,
            isLoading: isLoading,
            isSendingOtp: state.isSendingOtp,
            codeSentAt: state.codeSentAt ?? codeSentAt,
            onResendOtp: () => context.read<VerifyOtpBloc>().add(
              VerifyOtpEvent.resendOtpRequested(phone: phone),
            ),
            now: now,
            colors: colors,
          );
        },
      ),
    );
  }
}
