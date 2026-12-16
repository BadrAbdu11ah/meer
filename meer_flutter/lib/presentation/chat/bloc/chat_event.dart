part of 'chat_bloc.dart';

@freezed
sealed class ChatEvent with _$ChatEvent {
  const factory ChatEvent.loadRequested({
    required int orderId,
    int? currentUserProfileId,
  }) = ChatLoadRequested;

  const factory ChatEvent.loadOlderRequested() = ChatLoadOlderRequested;

  const factory ChatEvent.sendMessageRequested({required String message}) =
      ChatSendMessageRequested;

  const factory ChatEvent.reconnectRequested() = ChatReconnectRequested;

  const factory ChatEvent.markMessagesAsReadRequested({
    required int orderId,
    required int generation,
  }) = ChatMarkMessagesAsReadRequested;

  const factory ChatEvent.streamEventReceived({
    required ChatStreamEvent event,
    required int generation,
    required int streamGeneration,
  }) = ChatStreamEventReceived;

  const factory ChatEvent.streamFailed({
    required Object error,
    required StackTrace stackTrace,
    required int generation,
    required int streamGeneration,
  }) = ChatStreamFailed;
}
