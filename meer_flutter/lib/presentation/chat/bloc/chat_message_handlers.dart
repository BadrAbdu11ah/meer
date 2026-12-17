part of 'chat_bloc.dart';

extension ChatMessageHandlers on ChatBloc {
  Future<void> _onLoadRequested(
    ChatLoadRequested event,
    Emitter<ChatState> emit,
  ) async {
    final generation = ++_loadGeneration;
    _cancelScheduledMarkRead();

    _currentUserProfileId = event.currentUserProfileId;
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

    await _streamCoordinator.cancel();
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
      await _streamCoordinator.cancel();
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
      _reportUnexpectedError(error, stackTrace);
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
      _reportUnexpectedError(error, stackTrace);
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
}
