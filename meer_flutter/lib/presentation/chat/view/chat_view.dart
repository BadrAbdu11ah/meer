import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_flutter/core/theme/app_radius.dart';
import 'package:meer_flutter/presentation/chat/bloc/chat_bloc.dart';
import 'package:meer_flutter/presentation/chat/view/widgets/chat_closed_banner.dart';
import 'package:meer_flutter/presentation/chat/view/widgets/chat_message_composer.dart';
import 'package:meer_flutter/presentation/chat/view/widgets/chat_message_list.dart';

class ChatView extends StatelessWidget {
  const ChatView({
    super.key,
    required this.state,
    required this.currentUserProfileId,
  });

  final ChatLoaded state;
  final int currentUserProfileId;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final showConnectionError =
        state.error != null ||
        state.isStreamDisconnected ||
        state.isReconnecting;

    return Column(
      children: [
        if (showConnectionError)
          Container(
            key: const ValueKey('chat-inline-error'),
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.errorContainer,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: colors.onErrorContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        state.error ?? 'انقطع الاتصال',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colors.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
                if (state.isStreamDisconnected || state.isReconnecting)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      key: const ValueKey('chat-reconnect'),
                      onPressed: state.isReconnecting
                          ? null
                          : () {
                              context.read<ChatBloc>().add(
                                const ChatEvent.reconnectRequested(),
                              );
                            },
                      icon: state.isReconnecting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.refresh),
                      label: Text(
                        state.isReconnecting
                            ? 'جارٍ إعادة الاتصال'
                            : 'إعادة الاتصال',
                      ),
                    ),
                  ),
              ],
            ),
          ),
        if (state.isClosed) const ChatClosedBanner(),
        Expanded(
          child: ChatMessageList(
            state: state,
            currentUserProfileId: currentUserProfileId,
          ),
        ),
        if (!state.isClosed) ChatMessageComposer(state: state),
      ],
    );
  }
}
