import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/repository/chat_repository.dart';

part 'conversations_event.dart';
part 'conversations_state.dart';
part 'conversations_bloc.freezed.dart';

class ConversationsBloc extends Bloc<ConversationsEvent, ConversationsState> {
  ConversationsBloc(
    this._chatRepository, {
    int pageSize = 20,
  }) : _pageSize = pageSize,
       super(const ConversationsState.initial()) {
    if (pageSize < 1 || pageSize > 100) {
      throw ArgumentError.value(pageSize, 'pageSize', 'Must be from 1 to 100.');
    }

    on<ConversationsLoadRequested>(_onLoadRequested);
    on<ConversationsRefreshRequested>(_onRefreshRequested);
    on<ConversationsLoadMoreRequested>(_onLoadMoreRequested);
  }

  final ChatRepository _chatRepository;
  final int _pageSize;

  int _nextOffset = 0;
  bool _isLoadingFirstPage = false;
  bool _isLoadingMore = false;

  Future<void> _onLoadRequested(
    ConversationsLoadRequested event,
    Emitter<ConversationsState> emit,
  ) async {
    await _loadFirstPage(emit, showLoading: true);
  }

  Future<void> _onRefreshRequested(
    ConversationsRefreshRequested event,
    Emitter<ConversationsState> emit,
  ) async {
    await _loadFirstPage(emit, showLoading: false);
  }

  Future<void> _loadFirstPage(
    Emitter<ConversationsState> emit, {
    required bool showLoading,
  }) async {
    if (_isLoadingFirstPage || _isLoadingMore) return;
    _isLoadingFirstPage = true;
    final previous = _currentLoaded();

    if (previous != null && !showLoading) {
      emit(previous.copyWith(isRefreshing: true, error: null));
    } else {
      emit(const ConversationsState.loading());
    }

    try {
      final result = await _chatRepository.getMyConversations(
        limit: _pageSize,
        offset: 0,
      );
      if (emit.isDone) return;

      result.fold(
        (failure) {
          if (previous == null) {
            emit(ConversationsState.error(failure.message));
          } else {
            emit(
              (_currentLoaded() ?? previous).copyWith(
                isRefreshing: false,
                error: failure.message,
              ),
            );
          }
        },
        (conversations) {
          _nextOffset = conversations.length;
          emit(
            ConversationsState.loaded(
              conversations: _uniqueConversations(conversations),
              hasMore: conversations.length >= _pageSize,
            ),
          );
        },
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      if (emit.isDone) return;
      if (previous == null) {
        emit(const ConversationsState.error('تعذر تحميل المحادثات.'));
      } else {
        emit(
          (_currentLoaded() ?? previous).copyWith(
            isRefreshing: false,
            error: 'تعذر تحميل المحادثات.',
          ),
        );
      }
    } finally {
      _isLoadingFirstPage = false;
    }
  }

  Future<void> _onLoadMoreRequested(
    ConversationsLoadMoreRequested event,
    Emitter<ConversationsState> emit,
  ) async {
    final loaded = _currentLoaded();
    if (loaded == null ||
        !loaded.hasMore ||
        loaded.isLoadingMore ||
        _isLoadingFirstPage ||
        _isLoadingMore) {
      return;
    }

    _isLoadingMore = true;
    emit(loaded.copyWith(isLoadingMore: true, error: null));

    try {
      final result = await _chatRepository.getMyConversations(
        limit: _pageSize,
        offset: _nextOffset,
      );
      if (emit.isDone) return;

      result.fold(
        (failure) {
          final current = _currentLoaded() ?? loaded;
          emit(
            current.copyWith(
              isLoadingMore: false,
              error: failure.message,
            ),
          );
        },
        (page) {
          _nextOffset += page.length;
          final current = _currentLoaded() ?? loaded;
          emit(
            ConversationsState.loaded(
              conversations: _uniqueConversations([
                ...current.conversations,
                ...page,
              ]),
              hasMore: page.length >= _pageSize,
              error: null,
            ),
          );
        },
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      if (emit.isDone) return;
      final current = _currentLoaded() ?? loaded;
      emit(
        current.copyWith(
          isLoadingMore: false,
          error: 'تعذر تحميل المزيد من المحادثات.',
        ),
      );
    } finally {
      _isLoadingMore = false;
    }
  }

  List<ConversationPresentation> _uniqueConversations(
    Iterable<ConversationPresentation> conversations,
  ) {
    final byOrderId = <int, ConversationPresentation>{};
    for (final presentation in conversations) {
      byOrderId.putIfAbsent(
        presentation.conversation.orderId,
        () => presentation,
      );
    }
    return byOrderId.values.toList();
  }

  ConversationsLoaded? _currentLoaded() {
    return switch (state) {
      final ConversationsLoaded loaded => loaded,
      _ => null,
    };
  }
}
