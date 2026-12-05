import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/chat/bloc/chat_bloc.dart';
import 'package:meer_flutter/presentation/chat/view/widgets/chat_empty_state.dart';
import 'package:meer_flutter/presentation/chat/view/widgets/chat_message_bubble.dart';

class ChatMessageList extends StatefulWidget {
  const ChatMessageList({
    super.key,
    required this.state,
    required this.currentUserProfileId,
  });

  final ChatLoaded state;
  final int currentUserProfileId;

  @override
  State<ChatMessageList> createState() => _ChatMessageListState();
}

class _ChatMessageListState extends State<ChatMessageList> {
  static const _olderMessageThreshold = 160.0;
  static const _autoScrollThreshold = 120.0;

  final _scrollController = ScrollController();
  final _listKey = GlobalKey();
  final _messageRenderKeys = <String, GlobalKey>{};
  var _initialScrollPending = true;
  var _loadOlderRequested = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _scheduleInitialScroll();
  }

  @override
  void didUpdateWidget(covariant ChatMessageList oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (_initialScrollPending && widget.state.messages.isNotEmpty) {
      _scheduleInitialScroll();
    }

    final olderLoadCompleted =
        _loadOlderRequested &&
        !widget.state.isLoadingOlder &&
        (oldWidget.state.isLoadingOlder || oldWidget.state != widget.state);
    if (olderLoadCompleted) {
      _loadOlderRequested = false;
      if (widget.state.messages.length > oldWidget.state.messages.length &&
          _scrollController.hasClients) {
        final offsetBeforeLayout = _scrollController.offset;
        final extentBeforeLayout = _scrollController.position.maxScrollExtent;
        final anchor = _captureVisibleAnchor(oldWidget.state.messages);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_scrollController.hasClients) return;
          final position = _scrollController.position;
          final extentAfterLoading = position.maxScrollExtent;
          final target =
              offsetBeforeLayout + extentAfterLoading - extentBeforeLayout;
          _scrollController.jumpTo(
            target
                .clamp(position.minScrollExtent, position.maxScrollExtent)
                .toDouble(),
          );
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || !_scrollController.hasClients) return;
            final updatedPosition = _scrollController.position;
            final anchorObject = anchor?.key.currentContext?.findRenderObject();
            final double adjustment;
            if (anchor != null && anchorObject is RenderBox) {
              adjustment =
                  anchorObject.localToGlobal(Offset.zero).dy - anchor.globalTop;
            } else {
              adjustment = updatedPosition.maxScrollExtent - extentAfterLoading;
            }
            final adjustedTarget = _scrollController.offset + adjustment;
            _scrollController.jumpTo(
              adjustedTarget
                  .clamp(
                    updatedPosition.minScrollExtent,
                    updatedPosition.maxScrollExtent,
                  )
                  .toDouble(),
            );
          });
        });
      }
      return;
    }

    _removeUnusedKeys(widget.state.messages);

    final messagesChanged =
        oldWidget.state.messages.length != widget.state.messages.length;
    final loadedNewMessages =
        messagesChanged &&
        !oldWidget.state.isLoadingOlder &&
        !widget.state.isLoadingOlder;
    if (loadedNewMessages && _isNearBottom()) {
      _scheduleScrollToBottom();
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _scheduleInitialScroll() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _jumpToBottom();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scrollController.hasClients) return;
        _initialScrollPending = false;
        _jumpToBottom();
      });
    });
  }

  void _scheduleScrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _jumpToBottom();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scrollController.hasClients) {
          _jumpToBottom();
        }
      });
    });
  }

  void _jumpToBottom() {
    _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
  }

  bool _isNearBottom() {
    return _scrollController.hasClients &&
        _scrollController.position.extentAfter <= _autoScrollThreshold;
  }

  void _onScroll() {
    if (!_scrollController.hasClients ||
        _scrollController.position.pixels > _olderMessageThreshold ||
        !widget.state.hasMoreMessages ||
        widget.state.isLoadingOlder ||
        _loadOlderRequested) {
      return;
    }

    _loadOlderRequested = true;
    context.read<ChatBloc>().add(const ChatEvent.loadOlderRequested());
  }

  _VisibleAnchor? _captureVisibleAnchor(List<ChatMessage> messages) {
    final listObject = _listKey.currentContext?.findRenderObject();
    if (listObject is! RenderBox) return null;

    final viewportTop = listObject.localToGlobal(Offset.zero).dy;
    final viewportBottom = viewportTop + listObject.size.height;
    for (final message in messages) {
      final key = _messageRenderKeys[_messageKey(message)];
      if (key == null) continue;
      final object = key.currentContext?.findRenderObject();
      if (object is! RenderBox) continue;

      final top = object.localToGlobal(Offset.zero).dy;
      final bottom = top + object.size.height;
      if (bottom > viewportTop && top < viewportBottom) {
        return _VisibleAnchor(key: key, globalTop: top);
      }
    }
    return null;
  }

  void _removeUnusedKeys(List<ChatMessage> messages) {
    final usedKeys = messages.map(_messageKey).toSet();
    _messageRenderKeys.removeWhere((key, _) => !usedKeys.contains(key));
  }

  String _messageKey(ChatMessage message) {
    return message.id == null
        ? 'pending:${message.conversationId}:${message.senderId}:'
              '${message.createdAt.microsecondsSinceEpoch}:${message.message}'
        : 'id:${message.id}';
  }

  @override
  Widget build(BuildContext context) {
    final messages = widget.state.messages;
    if (messages.isEmpty) return const ChatEmptyState();

    final showOlderIndicator =
        widget.state.hasMoreMessages || widget.state.isLoadingOlder;

    return SizedBox.expand(
      key: _listKey,
      child: ListView.builder(
        key: const ValueKey('chat-message-list'),
        controller: _scrollController,
        findChildIndexCallback: (key) {
          if (key is! ValueKey<String>) return null;
          final index = messages.indexWhere(
            (message) => _messageKey(message) == key.value,
          );
          return index < 0 ? null : index + (showOlderIndicator ? 1 : 0);
        },
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        itemCount: messages.length + (showOlderIndicator ? 1 : 0),
        itemBuilder: (context, index) {
          if (showOlderIndicator && index == 0) {
            return SizedBox(
              key: const ValueKey('chat-older-loading'),
              height: 44,
              child: widget.state.isLoadingOlder
                  ? const Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : const SizedBox.shrink(),
            );
          }

          final messageIndex = index - (showOlderIndicator ? 1 : 0);
          final message = messages[messageIndex];
          final stableKey = _messageKey(message);
          final renderKey = _messageRenderKeys.putIfAbsent(
            stableKey,
            GlobalKey.new,
          );

          return KeyedSubtree(
            key: ValueKey(stableKey),
            child: Padding(
              key: renderKey,
              padding: const EdgeInsets.only(bottom: 10),
              child: ChatMessageBubble(
                key: ValueKey('chat-message-${message.id ?? stableKey}'),
                message: message,
                isOutgoing: message.senderId == widget.currentUserProfileId,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _VisibleAnchor {
  const _VisibleAnchor({
    required this.key,
    required this.globalTop,
  });

  final GlobalKey key;
  final double globalTop;
}
