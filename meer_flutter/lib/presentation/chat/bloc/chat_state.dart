part of 'chat_bloc.dart';

@freezed
sealed class ChatState with _$ChatState {
  const factory ChatState.initial() = ChatInitial;

  const factory ChatState.loading() = ChatLoading;

  const factory ChatState.loaded({
    required OrderConversation conversation,
    required List<ChatMessage> messages,
    required bool hasMoreMessages,
    required bool isClosed,
    @Default(false) bool isLoadingOlder,
    @Default(false) bool isSending,
    @Default(false) bool isStreamDisconnected,
    @Default(false) bool isReconnecting,
    @Default(0) int markedReadCount,
    String? error,
  }) = ChatLoaded;

  const factory ChatState.error(String message) = ChatError;
}
