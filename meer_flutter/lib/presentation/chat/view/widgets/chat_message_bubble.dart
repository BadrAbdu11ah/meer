import 'package:flutter/material.dart';
import 'package:meer_client/meer_client.dart';

class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.isOutgoing,
  });

  final ChatMessage message;
  final bool isOutgoing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final time = TimeOfDay.fromDateTime(
      message.createdAt.toLocal(),
    ).format(context);

    return Align(
      alignment: isOutgoing
          ? AlignmentDirectional.centerStart
          : AlignmentDirectional.centerEnd,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: isOutgoing
                ? colors.primaryContainer
                : colors.surfaceContainerHigh,
            borderRadius: BorderRadiusDirectional.only(
              topStart: const Radius.circular(16),
              topEnd: const Radius.circular(16),
              bottomStart: Radius.circular(isOutgoing ? 4 : 16),
              bottomEnd: Radius.circular(isOutgoing ? 16 : 4),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message.message,
                textDirection: TextDirection.rtl,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: isOutgoing
                      ? colors.onPrimaryContainer
                      : colors.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  time,
                  key: ValueKey('chat-message-time-${message.id}'),
                  textDirection: TextDirection.rtl,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: isOutgoing
                        ? colors.onPrimaryContainer.withValues(alpha: 0.75)
                        : colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
