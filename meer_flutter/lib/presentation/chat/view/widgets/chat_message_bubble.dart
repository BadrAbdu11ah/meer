import 'package:flutter/material.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/theme/app_radius.dart';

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
              topStart: const Radius.circular(AppRadius.lg),
              topEnd: const Radius.circular(AppRadius.lg),
              bottomStart: Radius.circular(isOutgoing ? 4 : AppRadius.lg),
              bottomEnd: Radius.circular(isOutgoing ? AppRadius.lg : 4),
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
