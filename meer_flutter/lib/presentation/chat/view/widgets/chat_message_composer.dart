import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_flutter/core/theme/app_radius.dart';
import 'package:meer_flutter/presentation/chat/bloc/chat_bloc.dart';

class ChatMessageComposer extends StatefulWidget {
  const ChatMessageComposer({
    super.key,
    required this.state,
  });

  final ChatLoaded state;

  @override
  State<ChatMessageComposer> createState() => _ChatMessageComposerState();
}

class _ChatMessageComposerState extends State<ChatMessageComposer> {
  final _textController = TextEditingController();
  var _pendingSubmission = false;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _send() {
    final message = _textController.text;
    if (message.trim().isEmpty ||
        message.length > 2000 ||
        widget.state.isSending) {
      return;
    }

    _pendingSubmission = true;
    context.read<ChatBloc>().add(
      ChatEvent.sendMessageRequested(message: message),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isSending = widget.state.isSending;

    return BlocListener<ChatBloc, ChatState>(
      listenWhen: (previous, current) =>
          _pendingSubmission &&
          previous is ChatLoaded &&
          current is ChatLoaded &&
          previous.isSending &&
          !current.isSending,
      listener: (context, state) {
        _pendingSubmission = false;
        if (state is ChatLoaded && state.error == null) {
          _textController.clear();
        }
      },
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('chat-message-input'),
                  controller: _textController,
                  enabled: !isSending,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: 2000,
                  maxLengthEnforcement: MaxLengthEnforcement.enforced,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(2000),
                  ],
                  buildCounter:
                      (
                        _, {
                        required currentLength,
                        required isFocused,
                        maxLength,
                      }) => null,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.send,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.start,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: 'اكتب رسالتك...',
                    filled: true,
                    fillColor: colors.surfaceContainerLow,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.xxl),
                      borderSide: BorderSide(color: colors.outlineVariant),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.xxl),
                      borderSide: BorderSide(color: colors.outlineVariant),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.xxl),
                      borderSide: BorderSide(color: colors.primary),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _textController,
                builder: (context, value, _) {
                  final canSend = !isSending && value.text.trim().isNotEmpty;
                  return IconButton.filled(
                    key: const ValueKey('chat-send-button'),
                    tooltip: 'إرسال',
                    onPressed: canSend ? _send : null,
                    icon: isSending
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
