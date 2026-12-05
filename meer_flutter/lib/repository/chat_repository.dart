import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/client.dart';
import 'package:meer_flutter/core/class/failure.dart';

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
      'تعذر تحميل المحادثات:',
    );
  }

  Future<Either<Failure, OrderConversation>> getMyConversation(int orderId) {
    return _call(
      () => _api.getMyConversation(orderId),
      'تعذر تحميل المحادثة:',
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
      'تعذر تحميل الرسائل:',
    );
  }

  Future<Either<Failure, ChatMessage>> sendMessage(
    int orderId,
    String message,
  ) {
    return _call(
      () => _api.sendMessage(orderId, message),
      'تعذر إرسال الرسالة:',
    );
  }

  Future<Either<Failure, int>> markMessagesAsRead(int orderId) {
    return _call(
      () => _api.markMessagesAsRead(orderId),
      'تعذر تحديث حالة قراءة الرسائل:',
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
                  _mapFailure(error, 'تعذر استقبال تحديثات المحادثة:'),
                  stackTrace,
                );
              },
            ),
          );
    } catch (error) {
      return Stream<ChatStreamEvent>.error(
        _mapFailure(error, 'تعذر بدء بث المحادثة:'),
      );
    }
  }

  Future<Either<Failure, T>> _call<T>(
    Future<T> Function() request,
    String failureMessage,
  ) async {
    try {
      return Right(await request());
    } catch (error) {
      return Left(_mapFailure(error, failureMessage));
    }
  }

  Failure _mapFailure(Object error, String failureMessage) {
    if (error is ServerpodClientNetworkException) {
      return const OfflineFailure(
        'تعذر الاتصال بالخادم. تحقق من اتصالك بالإنترنت ثم حاول مرة أخرى.',
      );
    }
    return ServerFailure('$failureMessage ${error.toString()}');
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
