part of 'conversations_bloc.dart';

@freezed
sealed class ConversationsEvent with _$ConversationsEvent {
  const factory ConversationsEvent.loadRequested() = ConversationsLoadRequested;

  const factory ConversationsEvent.refreshRequested() =
      ConversationsRefreshRequested;

  const factory ConversationsEvent.loadMoreRequested() =
      ConversationsLoadMoreRequested;
}
