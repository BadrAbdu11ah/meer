import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/error/error_mapper.dart';
import 'package:meer_flutter/presentation/chat/logic/chat_message_buffer.dart';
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
    on<ChatMarkMessagesAsReadRequested>(
      _onMarkMessagesAsReadRequested,
    );
    on<ChatStreamEventReceived>(_onStreamEventReceived);
    on<ChatStreamFailed>(_onStreamFailed);
    on<ChatReconnectRequested>(_onReconnectRequested);
  }

  final ChatRepository _chatRepository;
  final int _pageSize;

  StreamSubscription<ChatStreamEvent>? _streamSubscription;
  final ChatMessageBuffer _messageBuffer = ChatMessageBuffer();

  int _loadGeneration = 0;
  int? _activeOrderId;
  int? _activeConversationId;
  int _reconnectAttemptId = 0;
  bool _isLoadingMessages = false;
  bool _isLoadingOlder = false;
  bool _isSending = false;
  bool _pendingClosedEventReceived = false;
  DateTime? _pendingClosedAt;
  String? _pendingStreamError;
  int _streamGeneration = 0;
  bool _isReconnecting = false;
  bool _pendingStreamDisconnected = false;

  Future<void> _pendingStreamCancellation = Future<void>.value();

  static const Duration _markReadThrottle = Duration(
    milliseconds: 500,
  );

  Timer? _markReadTimer;

  int? _currentUserProfileId;

  bool _isMarkingMessagesAsRead = false;
  bool _hasPendingMarkRead = false;

  int? _pendingMarkReadOrderId;
  int? _pendingMarkReadGeneration;

  Future<void> _onLoadRequested(
    ChatLoadRequested event,
    Emitter<ChatState> emit,
  ) async {
    final generation = ++_loadGeneration;
    _cancelScheduledMarkRead();

    _currentUserProfileId = event.currentUserProfileId;
    ++_streamGeneration;
    _isReconnecting = false;
    _pendingStreamDisconnected = false;
    _activeOrderId = event.orderId;
    _activeConversationId = null;
    _isLoadingMessages = false;
    _isLoadingOlder = false;
    _isSending = false;
    _pendingClosedEventReceived = false;
    _pendingClosedAt = null;
    _pendingStreamError = null;
    _messageBuffer.clear();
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

    final pendingMessages = _messageBuffer.takePendingMessagesExcluding(
      messages,
    );

    _messageBuffer.registerMessages(messages);
    _isLoadingMessages = false;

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
        messages: _messageBuffer.merge([
          ...messages,
          ...pendingMessages,
        ]),
        hasMoreMessages: messages.length >= _pageSize,
        isStreamDisconnected: _pendingStreamDisconnected,
        isClosed: isClosed,
        error: _pendingStreamError,
      ),
    );

    await _markMessagesAsReadNow(
      event.orderId,
      generation,
      emit,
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
          final pending = _messageBuffer.takePendingMessages();
          _isLoadingOlder = false;
          emit(
            current.copyWith(
              messages: _messageBuffer.merge([...current.messages, ...pending]),
              isLoadingOlder: false,
              error: failure.message,
            ),
          );
        },
        (page) {
          final current = _currentLoaded() ?? loaded;
          _messageBuffer.registerMessages(page);
          final pending = _messageBuffer.takePendingMessages();
          _isLoadingOlder = false;
          emit(
            current.copyWith(
              messages: _messageBuffer.merge([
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
      final pending = _messageBuffer.takePendingMessages();
      _isLoadingOlder = false;
      final failure = mapErrorToFailure(
        error,
        fallbackMessage: 'تعذر تحميل الرسائل الأقدم. حاول مرة أخرى.',
        stackTrace: stackTrace,
      );
      emit(
        current.copyWith(
          messages: _messageBuffer.merge([...current.messages, ...pending]),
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
          _messageBuffer.registerMessages([message]);
          emit(
            current.copyWith(
              messages: _messageBuffer.merge([...current.messages, message]),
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

  Future<void> _onMarkMessagesAsReadRequested(
    ChatMarkMessagesAsReadRequested event,
    Emitter<ChatState> emit,
  ) async {
    if (event.generation != _loadGeneration ||
        event.orderId != _activeOrderId) {
      return;
    }

    final loaded = _currentLoaded();

    if (loaded == null || loaded.isClosed) return;

    await _markMessagesAsReadNow(
      event.orderId,
      event.generation,
      emit,
    );
  }

  Future<void> _markMessagesAsReadNow(
    int orderId,
    int generation,
    Emitter<ChatState> emit,
  ) async {
    if (generation != _loadGeneration ||
        orderId != _activeOrderId ||
        emit.isDone) {
      return;
    }

    if (_isMarkingMessagesAsRead) {
      _queuePendingMarkRead(orderId, generation);
      return;
    }

    _isMarkingMessagesAsRead = true;

    try {
      final result = await _chatRepository.markMessagesAsRead(orderId);

      if (generation != _loadGeneration ||
          orderId != _activeOrderId ||
          emit.isDone) {
        return;
      }

      final loaded = _currentLoaded();

      if (loaded == null || loaded.isClosed) return;

      result.fold(
        (failure) {
          emit(loaded.copyWith(error: failure.message));
        },
        (markedReadCount) {
          emit(loaded.copyWith(markedReadCount: markedReadCount));
        },
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      if (generation != _loadGeneration ||
          orderId != _activeOrderId ||
          emit.isDone) {
        return;
      }

      final loaded = _currentLoaded();

      if (loaded == null || loaded.isClosed) return;

      final failure = mapErrorToFailure(
        error,
        fallbackMessage: 'تعذر تحديث حالة قراءة الرسائل.',
        stackTrace: stackTrace,
      );

      emit(loaded.copyWith(error: failure.message));
    } finally {
      _isMarkingMessagesAsRead = false;
      _schedulePendingMarkRead();
    }
  }

  void _queuePendingMarkRead(int orderId, int generation) {
    _hasPendingMarkRead = true;
    _pendingMarkReadOrderId = orderId;
    _pendingMarkReadGeneration = generation;
  }

  void _schedulePendingMarkRead() {
    if (!_hasPendingMarkRead) return;

    final orderId = _pendingMarkReadOrderId;
    final generation = _pendingMarkReadGeneration;

    _hasPendingMarkRead = false;
    _pendingMarkReadOrderId = null;
    _pendingMarkReadGeneration = null;

    if (orderId == null ||
        generation == null ||
        generation != _loadGeneration ||
        orderId != _activeOrderId ||
        _currentLoaded()?.isClosed == true) {
      return;
    }

    _scheduleMarkMessagesAsRead(
      orderId: orderId,
      generation: generation,
    );
  }

  void _cancelScheduledMarkRead() {
    _markReadTimer?.cancel();
    _markReadTimer = null;

    _hasPendingMarkRead = false;
    _pendingMarkReadOrderId = null;
    _pendingMarkReadGeneration = null;
  }

  void _subscribeToConversation(int orderId, int generation) {
    final streamGeneration = ++_streamGeneration;

    try {
      _streamSubscription = _chatRepository
          .watchConversation(orderId)
          .listen(
            (event) {
              if (generation != _loadGeneration ||
                  streamGeneration != _streamGeneration ||
                  _pendingStreamDisconnected ||
                  event.conversationId != _activeConversationId) {
                return;
              }

              final message = event.message;

              if (event.type == 'message' && message != null) {
                final isRegistered = _messageBuffer.registerStreamMessage(
                  message,
                  bufferWhileLoading: _isLoadingMessages || _isLoadingOlder,
                );

                if (!isRegistered) return;

                final isIncomingUnreadMessage =
                    _currentUserProfileId != null &&
                    message.senderId != _currentUserProfileId &&
                    message.readAt == null;

                if (isIncomingUnreadMessage && !_isLoadingMessages) {
                  _scheduleMarkMessagesAsRead(
                    orderId: orderId,
                    generation: generation,
                  );
                }
              }

              add(
                ChatEvent.streamEventReceived(
                  event: event,
                  generation: generation,
                  streamGeneration: streamGeneration,
                ),
              );
            },
            onError: (Object error, StackTrace stackTrace) {
              if (generation == _loadGeneration &&
                  streamGeneration == _streamGeneration) {
                add(
                  ChatEvent.streamFailed(
                    error: error,
                    stackTrace: stackTrace,
                    generation: generation,
                    streamGeneration: streamGeneration,
                  ),
                );
              }
            },
          );
    } catch (error, stackTrace) {
      if (generation == _loadGeneration &&
          streamGeneration == _streamGeneration) {
        add(
          ChatEvent.streamFailed(
            error: error,
            stackTrace: stackTrace,
            generation: generation,
            streamGeneration: streamGeneration,
          ),
        );
      }
    }
  }

  void _onStreamEventReceived(
    ChatStreamEventReceived event,
    Emitter<ChatState> emit,
  ) {
    if (event.generation != _loadGeneration ||
        event.streamGeneration != _streamGeneration ||
        _pendingStreamDisconnected ||
        event.event.conversationId != _activeConversationId) {
      return;
    }

    if (event.event.type == 'closed') {
      _cancelScheduledMarkRead();
      _pendingStreamDisconnected = false;
      _pendingStreamError = null;
      _isReconnecting = false;

      ++_streamGeneration;

      unawaited(
        _cancelStreamSubscription().catchError((Object _) {}),
      );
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
            isStreamDisconnected: false,
            isReconnecting: false,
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
        messages: _messageBuffer.merge([...loaded.messages, message]),
        error: null,
      ),
    );
  }

  void _onStreamFailed(
    ChatStreamFailed event,
    Emitter<ChatState> emit,
  ) {
    if (event.generation != _loadGeneration ||
        event.streamGeneration != _streamGeneration) {
      return;
    }

    // Invalidate and cancel the failed subscription.
    ++_streamGeneration;

    unawaited(
      _cancelStreamSubscription().catchError((Object _) {}),
    );

    addError(event.error, event.stackTrace);

    final failure = event.error is Failure
        ? event.error as Failure
        : mapErrorToFailure(
            event.error,
            fallbackMessage: 'انقطع الاتصال',
            stackTrace: event.stackTrace,
          );

    // A closed conversation is not a connection failure.
    if (failure.code == 'CHAT_CLOSED') {
      _cancelScheduledMarkRead();
      _pendingClosedEventReceived = true;
      _pendingStreamDisconnected = false;
      _isReconnecting = false;

      final loaded = _currentLoaded();

      if (loaded == null) {
        _pendingStreamError = failure.message;
      } else {
        _emitClosedFailure(loaded, failure, emit);
      }

      return;
    }

    const message = 'انقطع الاتصال';

    _pendingStreamDisconnected = true;
    _pendingStreamError = message;
    _isReconnecting = false;

    final loaded = _currentLoaded();

    if (loaded == null) {
      return;
    }

    emit(
      loaded.copyWith(
        error: message,
        isStreamDisconnected: true,
        isReconnecting: false,
      ),
    );
  }

  Future<void> _onReconnectRequested(
    ChatReconnectRequested event,
    Emitter<ChatState> emit,
  ) async {
    final loaded = _currentLoaded();
    final orderId = _activeOrderId;
    final conversationId = _activeConversationId;
    final generation = _loadGeneration;

    if (loaded == null ||
        orderId == null ||
        conversationId == null ||
        loaded.isClosed ||
        !loaded.isStreamDisconnected ||
        _isReconnecting) {
      return;
    }

    final reconnectAttemptId = ++_reconnectAttemptId;

    _isReconnecting = true;

    emit(
      loaded.copyWith(
        isReconnecting: true,
        error: null,
      ),
    );

    // Invalidate events from the previous subscription.
    ++_streamGeneration;

    try {
      await _cancelStreamSubscription();

      if (generation != _loadGeneration ||
          emit.isDone ||
          orderId != _activeOrderId ||
          conversationId != _activeConversationId) {
        return;
      }

      final current = _currentLoaded();
      if (current == null || current.isClosed) return;

      _pendingStreamDisconnected = false;
      _pendingStreamError = null;

      // Subscribe before recovery to avoid missing new messages.
      _subscribeToConversation(orderId, generation);

      final streamGeneration = _streamGeneration;

      // Recover all messages received while disconnected.
      final recoveryFailure = await _recoverMessagesAfterReconnect(
        orderId: orderId,
        generation: generation,
        streamGeneration: streamGeneration,
        emit: emit,
      );

      if (generation != _loadGeneration ||
          streamGeneration != _streamGeneration ||
          emit.isDone) {
        return;
      }

      // A new stream failure or a closed event may have occurred
      // while the recovery requests were running.
      if (_pendingStreamDisconnected) return;

      final refreshed = _currentLoaded();
      if (refreshed == null || refreshed.isClosed) return;

      if (recoveryFailure != null) {
        _pendingStreamDisconnected = true;
        _pendingStreamError = recoveryFailure.message;
        _isReconnecting = false;

        // Invalidate and cancel the new subscription.
        ++_streamGeneration;

        emit(
          refreshed.copyWith(
            isStreamDisconnected: true,
            isReconnecting: false,
            error: recoveryFailure.message,
          ),
        );

        await _cancelStreamSubscription();
        return;
      }

      _pendingStreamDisconnected = false;
      _pendingStreamError = null;

      emit(
        refreshed.copyWith(
          isStreamDisconnected: false,
          isReconnecting: false,
          error: null,
        ),
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      if (generation != _loadGeneration || emit.isDone) return;

      final current = _currentLoaded();
      if (current == null || current.isClosed) return;

      const message = 'انقطع الاتصال';

      _pendingStreamDisconnected = true;
      _pendingStreamError = message;
      _isReconnecting = false;

      ++_streamGeneration;

      emit(
        current.copyWith(
          isStreamDisconnected: true,
          isReconnecting: false,
          error: message,
        ),
      );

      await _cancelStreamSubscription();
    } finally {
      if (generation == _loadGeneration &&
          reconnectAttemptId == _reconnectAttemptId) {
        _isReconnecting = false;
      }
    }
  }

  Future<Failure?> _recoverMessagesAfterReconnect({
    required int orderId,
    required int generation,
    required int streamGeneration,
    required Emitter<ChatState> emit,
  }) async {
    final initialLoaded = _currentLoaded();

    if (initialLoaded == null || initialLoaded.isClosed) {
      return null;
    }

    _isLoadingMessages = true;

    final recoveredMessages = <ChatMessage>[];

    DateTime? cursorCreatedAt;
    int? cursorMessageId;

    bool canContinueRecovery() {
      final current = _currentLoaded();

      return generation == _loadGeneration &&
          streamGeneration == _streamGeneration &&
          !_pendingStreamDisconnected &&
          !emit.isDone &&
          current != null &&
          !current.isClosed;
    }

    try {
      // Begin after the latest message already displayed.
      if (initialLoaded.messages.isNotEmpty) {
        final latestMessage = initialLoaded.messages.last;

        if (latestMessage.id == null) {
          throw StateError(
            'The latest displayed message has no persisted ID.',
          );
        }

        cursorCreatedAt = latestMessage.createdAt;
        cursorMessageId = latestMessage.id;
      }

      while (true) {
        if (!canContinueRecovery()) return null;

        final result = await _chatRepository.getMessagesAfter(
          orderId,
          limit: _pageSize,
          afterCreatedAt: cursorCreatedAt,
          afterMessageId: cursorMessageId,
        );

        if (!canContinueRecovery()) return null;

        final failure = result.fold<Failure?>(
          (failure) => failure,
          (_) => null,
        );

        if (failure != null) return failure;

        final page = result.fold(
          (_) => const <ChatMessage>[],
          (messages) => messages,
        );

        if (page.isEmpty) break;

        // Register server messages to prevent later stream duplicates.
        _messageBuffer.registerMessages(page);
        recoveredMessages.addAll(page);

        final lastMessage = page.last;

        if (lastMessage.id == null) {
          throw StateError(
            'A recovered message has no persisted ID.',
          );
        }

        cursorCreatedAt = lastMessage.createdAt;
        cursorMessageId = lastMessage.id;

        // A full page may have more messages after it.
        if (page.length < _pageSize) break;
      }

      if (!canContinueRecovery()) return null;

      // Stream messages received during recovery were buffered.
      final pendingMessages = _messageBuffer.takePendingMessages();

      final current = _currentLoaded();

      if (current == null || current.isClosed) return null;

      final newMessages = [
        ...recoveredMessages,
        ...pendingMessages,
      ];

      emit(
        current.copyWith(
          messages: _messageBuffer.merge([
            ...current.messages,
            ...newMessages,
          ]),
        ),
      );

      // Mark recovered incoming unread messages as read.
      final hasUnreadIncomingMessages =
          _currentUserProfileId != null &&
          newMessages.any(
            (message) =>
                message.senderId != _currentUserProfileId &&
                message.readAt == null,
          );

      if (hasUnreadIncomingMessages) {
        _scheduleMarkMessagesAsRead(
          orderId: orderId,
          generation: generation,
        );
      }

      return null;
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      return mapErrorToFailure(
        error,
        fallbackMessage: 'تعذر استعادة رسائل المحادثة. حاول مرة أخرى.',
        stackTrace: stackTrace,
      );
    } finally {
      // Do not overwrite the loading state of a newer conversation.
      if (generation == _loadGeneration) {
        _isLoadingMessages = false;
      }
    }
  }

  void _scheduleMarkMessagesAsRead({
    required int orderId,
    required int generation,
  }) {
    if (generation != _loadGeneration ||
        orderId != _activeOrderId ||
        _currentLoaded()?.isClosed == true) {
      return;
    }

    // If a request is already running, remember that another
    // request is needed after it completes.
    if (_isMarkingMessagesAsRead) {
      _queuePendingMarkRead(orderId, generation);
      return;
    }

    // Several messages within the same 500ms window share one request.
    if (_markReadTimer?.isActive == true) return;

    _markReadTimer = Timer(_markReadThrottle, () {
      _markReadTimer = null;

      if (generation != _loadGeneration || orderId != _activeOrderId) {
        return;
      }

      add(
        ChatEvent.markMessagesAsReadRequested(
          orderId: orderId,
          generation: generation,
        ),
      );
    });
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
    _cancelScheduledMarkRead();
    emit(
      loaded.copyWith(
        conversation: loaded.conversation.copyWith(status: 'closed'),
        isStreamDisconnected: false,
        isReconnecting: false,
        isClosed: true,
        isSending: false,
        error: failure.message,
      ),
    );
  }

  ChatLoaded? _currentLoaded() {
    return switch (state) {
      final ChatLoaded loaded => loaded,
      _ => null,
    };
  }

  Future<void> _cancelStreamSubscription() {
    final subscription = _streamSubscription;
    _streamSubscription = null;

    if (subscription == null) {
      return _pendingStreamCancellation;
    }

    _pendingStreamCancellation = _pendingStreamCancellation
        .catchError((_) {})
        .then((_) => subscription.cancel());

    return _pendingStreamCancellation;
  }

  @override
  Future<void> close() async {
    _loadGeneration++;
    _streamGeneration++;

    _cancelScheduledMarkRead();

    try {
      await _cancelStreamSubscription();
    } finally {
      await super.close();
    }
  }
}
