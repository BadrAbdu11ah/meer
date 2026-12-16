import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/error/error_mapper.dart';

abstract interface class ChatApi {
  Future<List<ConversationPresentation>> getMyConversations({
    required int limit,
    required int offset,
  });

  Future<OrderConversation> getMyConversation(int orderId);

  Future<List<ChatMessage>> getMessages(
    int orderId, {
    required int limit,
    required DateTime? cursorCreatedAt,
    required int? cursorMessageId,
  });

  Future<List<ChatMessage>> getMessagesAfter(
    int orderId, {
    required int limit,
    DateTime? afterCreatedAt,
    int? afterMessageId,
  });

  Future<ChatMessage> sendMessage(int orderId, String message);

  Future<int> markMessagesAsRead(int orderId);

  Stream<ChatStreamEvent> watchConversation(int orderId);
}

class ChatRepository {
  ChatRepository({ChatApi? api}) : _api = api ?? _ServerpodChatApi();

  final ChatApi _api;

  Future<Either<Failure, List<ConversationPresentation>>> getMyConversations({
    int limit = 20,
    int offset = 0,
  }) {
    return _call(
      () => _api.getMyConversations(limit: limit, offset: offset),
      'تعذر تحميل المحادثات. حاول مرة أخرى.',
    );
  }

  Future<Either<Failure, OrderConversation>> getMyConversation(int orderId) {
    return _call(
      () => _api.getMyConversation(orderId),
      'تعذر تحميل المحادثة. حاول مرة أخرى.',
    );
  }

  Future<Either<Failure, List<ChatMessage>>> getMessages(
    int orderId, {
    int limit = 30,
    DateTime? cursorCreatedAt,
    int? cursorMessageId,
  }) {
    return _call(
      () => _api.getMessages(
        orderId,
        limit: limit,
        cursorCreatedAt: cursorCreatedAt,
        cursorMessageId: cursorMessageId,
      ),
      'تعذر تحميل الرسائل. حاول مرة أخرى.',
    );
  }

  Future<Either<Failure, List<ChatMessage>>> getMessagesAfter(
    int orderId, {
    int limit = 30,
    DateTime? afterCreatedAt,
    int? afterMessageId,
  }) {
    return _call(
      () => _api.getMessagesAfter(
        orderId,
        limit: limit,
        afterCreatedAt: afterCreatedAt,
        afterMessageId: afterMessageId,
      ),
      'تعذر استعادة رسائل المحادثة. حاول مرة أخرى.',
    );
  }

  Future<Either<Failure, ChatMessage>> sendMessage(
    int orderId,
    String message,
  ) {
    return _call(
      () => _api.sendMessage(orderId, message),
      'تعذر إرسال الرسالة. حاول مرة أخرى.',
    );
  }

  Future<Either<Failure, int>> markMessagesAsRead(int orderId) {
    return _call(
      () => _api.markMessagesAsRead(orderId),
      'تعذر تحديث حالة قراءة الرسائل. حاول مرة أخرى.',
    );
  }

  Stream<ChatStreamEvent> watchConversation(int orderId) {
    try {
      return _api
          .watchConversation(orderId)
          .transform(
            StreamTransformer<ChatStreamEvent, ChatStreamEvent>.fromHandlers(
              handleError: (error, stackTrace, sink) {
                sink.addError(
                  _mapFailure(
                    error,
                    'انقطع الاتصال',
                    stackTrace: stackTrace,
                  ),
                  stackTrace,
                );
              },
            ),
          );
    } catch (error, stackTrace) {
      return Stream<ChatStreamEvent>.error(
        _mapFailure(
          error,
          'انقطع الاتصال',
          stackTrace: stackTrace,
        ),
      );
    }
  }

  Future<Either<Failure, T>> _call<T>(
    Future<T> Function() request,
    String failureMessage,
  ) async {
    try {
      return Right(await request());
    } catch (error, stackTrace) {
      return Left(
        _mapFailure(error, failureMessage, stackTrace: stackTrace),
      );
    }
  }

  Failure _mapFailure(
    Object error,
    String failureMessage, {
    StackTrace? stackTrace,
  }) {
    return mapErrorToFailure(
      error,
      fallbackMessage: failureMessage,
      stackTrace: stackTrace,
    );
  }
}

class _ServerpodChatApi implements ChatApi {
  @override
  Future<List<ConversationPresentation>> getMyConversations({
    required int limit,
    required int offset,
  }) {
    return client.chat.getMyConversations(limit: limit, offset: offset);
  }

  @override
  Future<OrderConversation> getMyConversation(int orderId) {
    return client.chat.getMyConversation(orderId);
  }

  @override
  Future<List<ChatMessage>> getMessages(
    int orderId, {
    required int limit,
    required DateTime? cursorCreatedAt,
    required int? cursorMessageId,
  }) {
    return client.chat.getMessages(
      orderId,
      limit: limit,
      cursorCreatedAt: cursorCreatedAt,
      cursorMessageId: cursorMessageId,
    );
  }

  @override
  Future<List<ChatMessage>> getMessagesAfter(
    int orderId, {
    required int limit,
    DateTime? afterCreatedAt,
    int? afterMessageId,
  }) {
    return client.chat.getMessagesAfter(
      orderId,
      limit: limit,
      afterCreatedAt: afterCreatedAt,
      afterMessageId: afterMessageId,
    );
  }

  @override
  Future<ChatMessage> sendMessage(int orderId, String message) {
    return client.chat.sendMessage(orderId, message);
  }

  @override
  Future<int> markMessagesAsRead(int orderId) {
    return client.chat.markMessagesAsRead(orderId);
  }

  @override
  Stream<ChatStreamEvent> watchConversation(int orderId) {
    return client.chat.watchConversation(orderId);
  }
}
