import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/error/error_mapper.dart';
import 'package:meer_flutter/repository/chat_repository.dart';

part 'chat_event.dart';
part 'chat_state.dart';
part 'chat_bloc.freezed.dart';

class ChatBloc extends Bloc<ChatEvent, ChatState> {
  ChatBloc(
    this._chatRepository, {
    int pageSize = 30,
  }) : _pageSize = pageSize,
       super(const ChatState.initial()) {
    if (pageSize < 1 || pageSize > 200) {
      throw ArgumentError.value(pageSize, 'pageSize', 'Must be from 1 to 200.');
    }

    on<ChatLoadRequested>(_onLoadRequested);
    on<ChatLoadOlderRequested>(_onLoadOlderRequested);
    on<ChatSendMessageRequested>(_onSendMessageRequested);
    on<ChatStreamEventReceived>(_onStreamEventReceived);
    on<ChatStreamFailed>(_onStreamFailed);
  }

  final ChatRepository _chatRepository;
  final int _pageSize;

  StreamSubscription<ChatStreamEvent>? _streamSubscription;
  final Set<String> _knownMessageKeys = {};
  final Map<String, ChatMessage> _pendingStreamMessages = {};

  int _loadGeneration = 0;
  int? _activeOrderId;
  int? _activeConversationId;
  bool _isLoadingMessages = false;
  bool _isLoadingOlder = false;
  bool _isSending = false;
  bool _pendingClosedEventReceived = false;
  DateTime? _pendingClosedAt;
  String? _pendingStreamError;

  Future<void> _onLoadRequested(
    ChatLoadRequested event,
    Emitter<ChatState> emit,
  ) async {
    final generation = ++_loadGeneration;
    _activeOrderId = event.orderId;
    _activeConversationId = null;
    _isLoadingMessages = false;
    _isLoadingOlder = false;
    _isSending = false;
    _pendingClosedEventReceived = false;
    _pendingClosedAt = null;
    _pendingStreamError = null;
    _knownMessageKeys.clear();
    _pendingStreamMessages.clear();
    emit(const ChatState.loading());

    await _cancelStreamSubscription();
    if (generation != _loadGeneration || emit.isDone) return;

    final conversationResult = await _chatRepository.getMyConversation(
      event.orderId,
    );
    if (generation != _loadGeneration || emit.isDone) return;

    final conversation = conversationResult.fold(
      (failure) => null,
      (value) => value,
    );
    if (conversation == null || conversation.id == null) {
      emit(
        ChatState.error(
          conversationResult.fold(
            (failure) => failure.message,
            (_) => 'تعذر تحميل معرّف المحادثة.',
          ),
        ),
      );
      return;
    }

    _activeConversationId = conversation.id;
    _isLoadingMessages = true;
    _subscribeToConversation(event.orderId, generation);

    final messagesResult = await _chatRepository.getMessages(
      event.orderId,
      limit: _pageSize,
      cursorCreatedAt: null,
      cursorMessageId: null,
    );
    if (generation != _loadGeneration || emit.isDone) return;

    final messages = messagesResult.fold(
      (failure) => null,
      (value) => value,
    );
    if (messages == null) {
      _isLoadingMessages = false;
      await _cancelStreamSubscription();
      if (generation != _loadGeneration || emit.isDone) return;
      emit(
        ChatState.error(
          messagesResult.fold(
            (failure) => failure.message,
            (_) => 'تعذر تحميل الرسائل.',
          ),
        ),
      );
      return;
    }

    final messageKeys = messages.map(_messageKey).toSet();
    final pendingMessages = _pendingStreamMessages.entries
        .where((entry) => !messageKeys.contains(entry.key))
        .map((entry) => entry.value)
        .toList();
    _knownMessageKeys.addAll(messageKeys);
    _isLoadingMessages = false;
    _pendingStreamMessages.clear();

    var currentConversation = conversation;
    final closedAt = _pendingClosedEventReceived
        ? _pendingClosedAt
        : conversation.closedAt;
    final isClosed =
        _pendingClosedEventReceived || conversation.status == 'closed';
    if (isClosed &&
        (conversation.status != 'closed' ||
            conversation.closedAt != closedAt)) {
      currentConversation = conversation.copyWith(
        status: 'closed',
        closedAt: closedAt,
      );
    }

    emit(
      ChatState.loaded(
        conversation: currentConversation,
        messages: _mergeMessages([
          ...messages,
          ...pendingMessages,
        ]),
        hasMoreMessages: messages.length >= _pageSize,
        isClosed: isClosed,
        error: _pendingStreamError,
      ),
    );

    final readResult = await _chatRepository.markMessagesAsRead(event.orderId);
    if (generation != _loadGeneration || emit.isDone) return;

    final loaded = _currentLoaded();
    if (loaded == null) return;
    readResult.fold(
      (failure) {
        emit(loaded.copyWith(error: failure.message));
      },
      (markedReadCount) {
        emit(loaded.copyWith(markedReadCount: markedReadCount));
      },
    );
  }

  Future<void> _onLoadOlderRequested(
    ChatLoadOlderRequested event,
    Emitter<ChatState> emit,
  ) async {
    final loaded = _currentLoaded();
    final orderId = _activeOrderId;
    final generation = _loadGeneration;
    if (loaded == null ||
        orderId == null ||
        !loaded.hasMoreMessages ||
        loaded.isLoadingOlder ||
        _isLoadingMessages ||
        _isLoadingOlder) {
      return;
    }

    _isLoadingOlder = true;
    final oldestMessage = loaded.messages.isEmpty
        ? null
        : loaded.messages.first;
    if (oldestMessage?.id == null) {
      _isLoadingOlder = false;
      emit(
        loaded.copyWith(
          isLoadingOlder: false,
          error: 'تعذر تحديد موضع الرسائل الأقدم.',
        ),
      );
      return;
    }
    emit(loaded.copyWith(isLoadingOlder: true, error: null));

    try {
      final result = await _chatRepository.getMessages(
        orderId,
        limit: _pageSize,
        cursorCreatedAt: oldestMessage!.createdAt,
        cursorMessageId: oldestMessage.id,
      );
      if (generation != _loadGeneration || emit.isDone) return;

      result.fold(
        (failure) {
          final current = _currentLoaded() ?? loaded;
          final pending = _takePendingMessages();
          _isLoadingOlder = false;
          emit(
            current.copyWith(
              messages: _mergeMessages([...current.messages, ...pending]),
              isLoadingOlder: false,
              error: failure.message,
            ),
          );
        },
        (page) {
          final current = _currentLoaded() ?? loaded;
          _knownMessageKeys.addAll(page.map(_messageKey));
          final pending = _takePendingMessages();
          _isLoadingOlder = false;
          emit(
            current.copyWith(
              messages: _mergeMessages([
                ...page,
                ...current.messages,
                ...pending,
              ]),
              hasMoreMessages: page.length >= _pageSize,
              isLoadingOlder: false,
            ),
          );
        },
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      if (generation != _loadGeneration || emit.isDone) return;
      final current = _currentLoaded() ?? loaded;
      final pending = _takePendingMessages();
      _isLoadingOlder = false;
      final failure = mapErrorToFailure(
        error,
        fallbackMessage: 'تعذر تحميل الرسائل الأقدم. حاول مرة أخرى.',
        stackTrace: stackTrace,
      );
      emit(
        current.copyWith(
          messages: _mergeMessages([...current.messages, ...pending]),
          isLoadingOlder: false,
          error: failure.message,
        ),
      );
    } finally {
      if (generation == _loadGeneration) {
        _isLoadingOlder = false;
      }
    }
  }

  Future<void> _onSendMessageRequested(
    ChatSendMessageRequested event,
    Emitter<ChatState> emit,
  ) async {
    final loaded = _currentLoaded();
    final orderId = _activeOrderId;
    final generation = _loadGeneration;
    if (loaded == null ||
        orderId == null ||
        loaded.isClosed ||
        loaded.isSending ||
        _isSending) {
      return;
    }

    if (event.message.trim().isEmpty) {
      emit(loaded.copyWith(error: 'لا يمكن إرسال رسالة فارغة.'));
      return;
    }
    if (event.message.length > 2000) {
      emit(loaded.copyWith(error: 'يجب ألا تتجاوز الرسالة 2000 حرف.'));
      return;
    }

    _isSending = true;
    emit(loaded.copyWith(isSending: true, error: null));
    try {
      final result = await _chatRepository.sendMessage(
        orderId,
        event.message,
      );
      if (generation != _loadGeneration || emit.isDone) return;

      final current = _currentLoaded() ?? loaded;
      result.fold(
        (failure) {
          _emitFailureToLoaded(current, failure, emit);
        },
        (message) {
          _knownMessageKeys.add(_messageKey(message));
          emit(
            current.copyWith(
              messages: _mergeMessages([...current.messages, message]),
              isSending: false,
              error: null,
            ),
          );
        },
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      if (generation != _loadGeneration || emit.isDone) return;
      final current = _currentLoaded() ?? loaded;
      final failure = mapErrorToFailure(
        error,
        fallbackMessage: 'تعذر إرسال الرسالة. حاول مرة أخرى.',
        stackTrace: stackTrace,
      );
      _emitFailureToLoaded(current, failure, emit);
    } finally {
      if (generation == _loadGeneration) {
        _isSending = false;
      }
    }
  }

  void _subscribeToConversation(int orderId, int generation) {
    _streamSubscription = _chatRepository
        .watchConversation(orderId)
        .listen(
          (event) {
            if (generation != _loadGeneration ||
                event.conversationId != _activeConversationId) {
              return;
            }

            final message = event.message;
            if (event.type == 'message' && message != null) {
              final key = _messageKey(message);
              if (!_knownMessageKeys.add(key)) return;
              if (_isLoadingMessages || _isLoadingOlder) {
                _pendingStreamMessages[key] = message;
              }
            }
            add(
              ChatEvent.streamEventReceived(
                event: event,
                generation: generation,
              ),
            );
          },
          onError: (Object error, StackTrace stackTrace) {
            if (generation == _loadGeneration) {
              add(
                ChatEvent.streamFailed(
                  error: error,
                  stackTrace: stackTrace,
                  generation: generation,
                ),
              );
            }
          },
        );
  }

  void _onStreamEventReceived(
    ChatStreamEventReceived event,
    Emitter<ChatState> emit,
  ) {
    if (event.generation != _loadGeneration ||
        event.event.conversationId != _activeConversationId) {
      return;
    }

    if (event.event.type == 'closed') {
      _pendingClosedEventReceived = true;
      _pendingClosedAt = event.event.closedAt;
      final loaded = _currentLoaded();
      if (loaded != null) {
        final closedAt = event.event.closedAt;
        emit(
          loaded.copyWith(
            conversation: loaded.conversation.copyWith(
              status: 'closed',
              closedAt: closedAt,
            ),
            isClosed: true,
          ),
        );
      }
      return;
    }

    final message = event.event.message;
    if (event.event.type != 'message' ||
        message == null ||
        _isLoadingMessages ||
        _isLoadingOlder) {
      return;
    }

    final loaded = _currentLoaded();
    if (loaded == null) return;
    emit(
      loaded.copyWith(
        messages: _mergeMessages([...loaded.messages, message]),
        error: null,
      ),
    );
  }

  void _onStreamFailed(
    ChatStreamFailed event,
    Emitter<ChatState> emit,
  ) {
    if (event.generation != _loadGeneration) return;
    addError(event.error, event.stackTrace);
    final failure = event.error is Failure
        ? event.error as Failure
        : mapErrorToFailure(
            event.error,
            fallbackMessage: 'انقطع الاتصال',
            stackTrace: event.stackTrace,
          );
    if (failure.code == 'CHAT_CLOSED') {
      _pendingClosedEventReceived = true;
      final loaded = _currentLoaded();
      if (loaded == null) {
        _pendingStreamError = failure.message;
      } else {
        _emitClosedFailure(loaded, failure, emit);
      }
      return;
    }

    const message = 'انقطع الاتصال';
    final loaded = _currentLoaded();
    if (loaded == null) {
      _pendingStreamError = message;
    } else {
      emit(loaded.copyWith(error: message));
    }
  }

  void _emitFailureToLoaded(
    ChatLoaded loaded,
    Failure failure,
    Emitter<ChatState> emit,
  ) {
    if (failure.code == 'CHAT_CLOSED') {
      _pendingClosedEventReceived = true;
      _emitClosedFailure(loaded, failure, emit);
      return;
    }

    emit(
      loaded.copyWith(
        isSending: false,
        error: failure.message,
      ),
    );
  }

  void _emitClosedFailure(
    ChatLoaded loaded,
    Failure failure,
    Emitter<ChatState> emit,
  ) {
    emit(
      loaded.copyWith(
        conversation: loaded.conversation.copyWith(status: 'closed'),
        isClosed: true,
        isSending: false,
        error: failure.message,
      ),
    );
  }

  List<ChatMessage> _takePendingMessages() {
    final messages = _pendingStreamMessages.values.toList();
    _pendingStreamMessages.clear();
    return messages;
  }

  List<ChatMessage> _mergeMessages(Iterable<ChatMessage> messages) {
    final byKey = <String, ChatMessage>{};
    for (final message in messages) {
      byKey.putIfAbsent(_messageKey(message), () => message);
    }
    final result = byKey.values.toList()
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
    if (id != null) return 'id:$id';
    return 'message:${message.conversationId}:${message.senderId}:'
        '${message.createdAt.microsecondsSinceEpoch}:${message.message}';
  }

  ChatLoaded? _currentLoaded() {
    return switch (state) {
      final ChatLoaded loaded => loaded,
      _ => null,
    };
  }

  Future<void> _cancelStreamSubscription() async {
    await _streamSubscription?.cancel();
    _streamSubscription = null;
  }

  @override
  Future<void> close() async {
    _loadGeneration++;
    await _cancelStreamSubscription();
    return super.close();
  }
}
