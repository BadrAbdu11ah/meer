import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_flutter/core/id/injection.dart';
import 'package:meer_flutter/presentation/chat/bloc/chat_bloc.dart';
import 'package:meer_flutter/presentation/chat/view/chat_view.dart';
import 'package:meer_flutter/presentation/shared/widgets/app_page_header.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({
    super.key,
    required this.orderId,
    required this.currentUserProfileId,
    this.bloc,
  });

  final int orderId;
  final int currentUserProfileId;
  final ChatBloc? bloc;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ChatBloc>(
      create: (_) {
        final chatBloc = bloc ?? sl<ChatBloc>();
        chatBloc.add(
          ChatEvent.loadRequested(
            orderId: orderId,
            currentUserProfileId: currentUserProfileId,
          ),
        );
        return chatBloc;
      },
      child: Builder(
        builder: (context) {
          final navigator = Navigator.of(context);
          return Scaffold(
            body: Column(
              children: [
                AppPageHeader(
                  title: 'المحادثة',
                  subtitle: 'طلب رقم #$orderId',
                  showBackButton: navigator.canPop(),
                  onBack: () => navigator.maybePop(),
                ),
                Expanded(
                  child: BlocBuilder<ChatBloc, ChatState>(
                    builder: (context, state) {
                      if (state is ChatInitial || state is ChatLoading) {
                        return const Center(
                          child: CircularProgressIndicator(
                            key: ValueKey('chat-initial-progress'),
                          ),
                        );
                      }

                      if (state is ChatError) {
                        return _ChatLoadError(
                          message: state.message,
                          onRetry: () {
                            context.read<ChatBloc>().add(
                              ChatEvent.loadRequested(
                                orderId: orderId,
                                currentUserProfileId: currentUserProfileId,
                              ),
                            );
                          },
                        );
                      }

                      return ChatView(
                        state: state as ChatLoaded,
                        currentUserProfileId: currentUserProfileId,
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ChatLoadError extends StatelessWidget {
  const _ChatLoadError({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: colors.error),
            const SizedBox(height: 12),
            Text(
              'تعذر تحميل المحادثة',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const ValueKey('chat-retry'),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      ),
    );
  }
}
