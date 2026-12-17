part of 'chat_bloc.dart';

extension ChatReadHandlers on ChatBloc {
  Future<void> _onMarkMessagesAsReadRequested(
    ChatMarkMessagesAsReadRequested event,
    Emitter<ChatState> emit,
  ) async {
    final isScheduledRequest = _readCoordinator.acceptScheduledRequest(
      orderId: event.orderId,
      generation: event.generation,
    );

    if (!isScheduledRequest) return;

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

    if (!_readCoordinator.tryStartRequest(
      orderId: orderId,
      generation: generation,
    )) {
      return;
    }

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
      _reportUnexpectedError(error, stackTrace);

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
      _readCoordinator.completeRequest();
    }
  }

  void _cancelScheduledMarkRead() {
    _readCoordinator.cancel();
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

    _readCoordinator.schedule(
      orderId: orderId,
      generation: generation,
    );
  }
}
