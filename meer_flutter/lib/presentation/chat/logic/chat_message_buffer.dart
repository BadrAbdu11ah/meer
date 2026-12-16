import 'package:meer_client/meer_client.dart';

/// Manages message identity, deduplication, pending stream messages,
/// and chronological merging for a single chat conversation.
class ChatMessageBuffer {
  final Set<String> _knownMessageKeys = {};
  final Map<String, ChatMessage> _pendingStreamMessages = {};

  /// Clears all known and pending messages.
  ///
  /// Call this when loading a different conversation.
  void clear() {
    _knownMessageKeys.clear();
    _pendingStreamMessages.clear();
  }

  /// Registers a stream message.
  ///
  /// Returns false when the message was already registered.
  /// A new message is buffered only while messages are being loaded.
  bool registerStreamMessage(
    ChatMessage message, {
    required bool bufferWhileLoading,
  }) {
    final key = _messageKey(message);

    if (!_knownMessageKeys.add(key)) {
      return false;
    }

    if (bufferWhileLoading) {
      _pendingStreamMessages[key] = message;
    }

    return true;
  }

  /// Registers messages received from the server.
  ///
  /// This prevents subsequent stream events from adding duplicates.
  void registerMessages(Iterable<ChatMessage> messages) {
    for (final message in messages) {
      _knownMessageKeys.add(_messageKey(message));
    }
  }

  /// Returns pending messages and removes them from the buffer.
  List<ChatMessage> takePendingMessages() {
    final messages = _pendingStreamMessages.values.toList();
    _pendingStreamMessages.clear();
    return messages;
  }

  /// Returns pending messages that are not already in [existing].
  ///
  /// All pending entries are removed, including messages excluded
  /// because they already exist in the server response.
  List<ChatMessage> takePendingMessagesExcluding(
    Iterable<ChatMessage> existing,
  ) {
    final existingKeys = existing.map(_messageKey).toSet();

    final messages = _pendingStreamMessages.entries
        .where((entry) => !existingKeys.contains(entry.key))
        .map((entry) => entry.value)
        .toList();

    _pendingStreamMessages.clear();
    return messages;
  }

  /// Deduplicates messages and sorts them chronologically.
  ///
  /// When two messages have the same creation time and both have IDs,
  /// their IDs are used as a tie-breaker.
  List<ChatMessage> merge(Iterable<ChatMessage> messages) {
    final messagesByKey = <String, ChatMessage>{};

    for (final message in messages) {
      messagesByKey.putIfAbsent(_messageKey(message), () => message);
    }

    final result = messagesByKey.values.toList()
      ..sort((first, second) {
        final byCreationTime = first.createdAt.compareTo(second.createdAt);
        if (byCreationTime != 0) return byCreationTime;

        if (first.id == null || second.id == null) return 0;

        return first.id!.compareTo(second.id!);
      });

    return result;
  }

  String _messageKey(ChatMessage message) {
    final id = message.id;

    if (id != null) {
      return 'id:$id';
    }

    return 'message:${message.conversationId}:${message.senderId}:'
        '${message.createdAt.microsecondsSinceEpoch}:${message.message}';
  }
}
