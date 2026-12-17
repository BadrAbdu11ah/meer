import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/error/error_mapper.dart';
import 'package:meer_flutter/presentation/chat/logic/chat_message_buffer.dart';
import 'package:meer_flutter/presentation/chat/logic/chat_message_recovery.dart';
import 'package:meer_flutter/presentation/chat/logic/chat_read_coordinator.dart';
import 'package:meer_flutter/presentation/chat/logic/chat_stream_coordinator.dart';
import 'package:meer_flutter/repository/chat_repository.dart';

part 'chat_event.dart';
part 'chat_state.dart';
part 'chat_message_handlers.dart';
part 'chat_read_handlers.dart';
part 'chat_stream_handlers.dart';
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

    _streamCoordinator = ChatStreamCoordinator();

    _readCoordinator = ChatReadCoordinator(
      onRequestReady: (request) {
        add(
          ChatEvent.markMessagesAsReadRequested(
            orderId: request.orderId,
            generation: request.generation,
          ),
        );
      },
    );

    _messageRecovery = ChatMessageRecovery(
      pageSize: _pageSize,
      loadPage:
          ({
            required int orderId,
            required int limit,
            DateTime? afterCreatedAt,
            int? afterMessageId,
          }) {
            return _chatRepository.getMessagesAfter(
              orderId,
              limit: limit,
              afterCreatedAt: afterCreatedAt,
              afterMessageId: afterMessageId,
            );
          },
    );

    on<ChatLoadRequested>(
      (event, emit) => _onLoadRequested(event, emit),
    );

    on<ChatLoadOlderRequested>(
      (event, emit) => _onLoadOlderRequested(event, emit),
    );

    on<ChatSendMessageRequested>(
      (event, emit) => _onSendMessageRequested(event, emit),
    );
    on<ChatMarkMessagesAsReadRequested>(
      (event, emit) => _onMarkMessagesAsReadRequested(event, emit),
    );
    on<ChatStreamEventReceived>(
      (event, emit) => _onStreamEventReceived(event, emit),
    );

    on<ChatStreamFailed>(
      (event, emit) => _onStreamFailed(event, emit),
    );

    on<ChatReconnectRequested>(
      (event, emit) => _onReconnectRequested(event, emit),
    );
  }

  late final ChatStreamCoordinator _streamCoordinator;
  late final ChatReadCoordinator _readCoordinator;
  late final ChatMessageRecovery _messageRecovery;
  final ChatRepository _chatRepository;
  final int _pageSize;

  final ChatMessageBuffer _messageBuffer = ChatMessageBuffer();

  int _loadGeneration = 0;
  int? _activeOrderId;
  int? _activeConversationId;
  int? _currentUserProfileId;
  int _reconnectAttemptId = 0;
  bool _isLoadingMessages = false;
  bool _isLoadingOlder = false;
  bool _isSending = false;
  bool _pendingClosedEventReceived = false;
  DateTime? _pendingClosedAt;
  String? _pendingStreamError;
  bool _isReconnecting = false;
  bool _pendingStreamDisconnected = false;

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

  void _reportUnexpectedError(
    Object error,
    StackTrace stackTrace,
  ) {
    addError(error, stackTrace);
  }

  @override
  Future<void> close() async {
    _loadGeneration++;

    _readCoordinator.dispose();

    try {
      await _streamCoordinator.dispose();
    } finally {
      await super.close();
    }
  }
}
