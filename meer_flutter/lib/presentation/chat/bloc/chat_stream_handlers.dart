part of 'chat_bloc.dart';

extension ChatStreamHandlers on ChatBloc {
  int _subscribeToConversation(int orderId, int generation) {
    return _streamCoordinator.subscribe(
      createStream: () => _chatRepository.watchConversation(orderId),
      onEvent: (event, streamGeneration) {
        if (generation != _loadGeneration ||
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
      onError: (error, stackTrace, streamGeneration) {
        if (generation == _loadGeneration) {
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
  }

  void _onStreamEventReceived(
    ChatStreamEventReceived event,
    Emitter<ChatState> emit,
  ) {
    if (event.generation != _loadGeneration ||
        !_streamCoordinator.isCurrent(event.streamGeneration) ||
        _pendingStreamDisconnected ||
        event.event.conversationId != _activeConversationId) {
      return;
    }

    if (event.event.type == 'closed') {
      _cancelScheduledMarkRead();
      _pendingStreamDisconnected = false;
      _pendingStreamError = null;
      _isReconnecting = false;

      unawaited(
        _streamCoordinator.cancel().catchError((Object _) {}),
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
        !_streamCoordinator.isCurrent(event.streamGeneration)) {
      return;
    }

    unawaited(
      _streamCoordinator.cancel().catchError((Object _) {}),
    );

    _reportUnexpectedError(event.error, event.stackTrace);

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

    try {
      await _streamCoordinator.cancel();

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
      final streamGeneration = _subscribeToConversation(
        orderId,
        generation,
      );

      // Recover all messages received while disconnected.
      final recoveryFailure = await _recoverMessagesAfterReconnect(
        orderId: orderId,
        generation: generation,
        streamGeneration: streamGeneration,
        emit: emit,
      );

      if (generation != _loadGeneration ||
          !_streamCoordinator.isCurrent(streamGeneration) ||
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
        final cancellation = _streamCoordinator.cancel();

        emit(
          refreshed.copyWith(
            isStreamDisconnected: true,
            isReconnecting: false,
            error: recoveryFailure.message,
          ),
        );

        await cancellation;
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
      _reportUnexpectedError(error, stackTrace);

      if (generation != _loadGeneration || emit.isDone) return;

      final current = _currentLoaded();
      if (current == null || current.isClosed) return;

      const message = 'انقطع الاتصال';

      _pendingStreamDisconnected = true;
      _pendingStreamError = message;
      _isReconnecting = false;

      final cancellation = _streamCoordinator.cancel();

      emit(
        current.copyWith(
          isStreamDisconnected: true,
          isReconnecting: false,
          error: message,
        ),
      );

      await cancellation;

      await _streamCoordinator.cancel();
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

    bool canContinueRecovery() {
      final current = _currentLoaded();

      return generation == _loadGeneration &&
          _streamCoordinator.isCurrent(streamGeneration) &&
          !_pendingStreamDisconnected &&
          !emit.isDone &&
          current != null &&
          !current.isClosed;
    }

    try {
      final recoveryResult = await _messageRecovery.recover(
        orderId: orderId,
        existingMessages: initialLoaded.messages,
        canContinue: canContinueRecovery,
      );

      if (recoveryResult == null || !canContinueRecovery()) {
        return null;
      }

      final recoveryFailure = recoveryResult.fold<Failure?>(
        (failure) => failure,
        (_) => null,
      );

      if (recoveryFailure != null) {
        return recoveryFailure;
      }

      final recoveredMessages = recoveryResult.fold(
        (_) => const <ChatMessage>[],
        (messages) => messages,
      );

      // Register recovered messages to prevent stream duplicates.
      _messageBuffer.registerMessages(recoveredMessages);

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
      _reportUnexpectedError(error, stackTrace);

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
}
