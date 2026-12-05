part of 'chat_bloc.dart';

@freezed
sealed class ChatEvent with _$ChatEvent {
  const factory ChatEvent.loadRequested({required int orderId}) =
      ChatLoadRequested;

  const factory ChatEvent.loadOlderRequested() = ChatLoadOlderRequested;

  const factory ChatEvent.sendMessageRequested({required String message}) =
      ChatSendMessageRequested;

  const factory ChatEvent.streamEventReceived({
    required ChatStreamEvent event,
    required int generation,
  }) = ChatStreamEventReceived;

  const factory ChatEvent.streamFailed({
    required Object error,
    required StackTrace stackTrace,
    required int generation,
  }) = ChatStreamFailed;
}
