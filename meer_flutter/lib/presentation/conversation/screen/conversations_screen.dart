import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/id/injection.dart';
import 'package:meer_flutter/core/routes/app_navigator.dart';
import 'package:meer_flutter/presentation/conversation/bloc/conversations_bloc.dart';
import 'package:meer_flutter/presentation/conversation/view/conversations_view.dart';
import 'package:meer_flutter/presentation/shared/widgets/app_page_header.dart';

class ConversationsScreen extends StatelessWidget {
  const ConversationsScreen({
    super.key,
    this.bloc,
    this.onConversationTap,
  });

  final ConversationsBloc? bloc;
  final ValueChanged<ConversationPresentation>? onConversationTap;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ConversationsBloc>(
      create: (_) {
        final conversationsBloc = bloc ?? sl<ConversationsBloc>();
        conversationsBloc.add(const ConversationsEvent.loadRequested());
        return conversationsBloc;
      },
      child: Scaffold(
        body: Column(
          children: [
            AppPageHeader(
              title: 'المحادثات',
              subtitle: 'تابع محادثات طلباتك',
              showBackButton: Navigator.of(context).canPop(),
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: BlocBuilder<ConversationsBloc, ConversationsState>(
                builder: (context, state) {
                  if (state is ConversationsInitial ||
                      state is ConversationsLoading) {
                    return const Center(
                      child: CircularProgressIndicator(
                        key: ValueKey('conversations-initial-progress'),
                      ),
                    );
                  }

                  if (state is ConversationsError) {
                    return _ConversationsErrorView(message: state.message);
                  }

                  return ConversationsView(
                    state: state as ConversationsLoaded,
                    onConversationTap:
                        onConversationTap ??
                        (conversation) async {
                          await openChatForOrder(
                            context,
                            orderId: conversation.order.id,
                          );
                        },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConversationsErrorView extends StatelessWidget {
  const _ConversationsErrorView({required this.message});

  final String message;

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
              'تعذر تحميل المحادثات',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const ValueKey('conversations-retry'),
              onPressed: () {
                context.read<ConversationsBloc>().add(
                  const ConversationsEvent.loadRequested(),
                );
              },
              icon: const Icon(Icons.refresh),
              label: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      ),
    );
  }
}
