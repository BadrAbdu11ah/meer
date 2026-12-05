import 'package:flutter/material.dart';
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

    return Column(
      children: [
        if (state.error != null)
          Container(
            key: const ValueKey('chat-inline-error'),
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.errorContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.error_outline, color: colors.onErrorContainer),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    state.error!,
                    style: TextStyle(color: colors.onErrorContainer),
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
