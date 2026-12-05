part of 'conversations_bloc.dart';

@freezed
sealed class ConversationsState with _$ConversationsState {
  const factory ConversationsState.initial() = ConversationsInitial;

  const factory ConversationsState.loading() = ConversationsLoading;

  const factory ConversationsState.loaded({
    required List<ConversationPresentation> conversations,
    required bool hasMore,
    @Default(false) bool isLoadingMore,
    @Default(false) bool isRefreshing,
    String? error,
  }) = ConversationsLoaded;

  const factory ConversationsState.error(String message) = ConversationsError;
}
