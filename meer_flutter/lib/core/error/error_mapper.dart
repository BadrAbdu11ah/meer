import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';

const genericErrorMessage = 'تعذر إتمام العملية، حاول مرة أخرى.';
const offlineErrorMessage =
    'تعذر الاتصال بالخادم. تحقق من اتصالك بالإنترنت ثم حاول مرة أخرى.';

Failure mapErrorToFailure(
  Object error, {
  String fallbackMessage = genericErrorMessage,
  StackTrace? stackTrace,
}) {
  if (error is Failure) return error;

  if (error is MeerException) {
    final message = error.message.trim();
    return ServerFailure(
      message.isEmpty ? fallbackMessage : message,
      code: error.code,
    );
  }

  logErrorForDebug(error, stackTrace);

  if (error is ServerpodClientNetworkException ||
      error is SocketException ||
      error is TimeoutException ||
      error is HttpException ||
      error is HandshakeException) {
    return const OfflineFailure(offlineErrorMessage);
  }

  return ServerFailure(fallbackMessage);
}

void logErrorForDebug(Object error, [StackTrace? stackTrace]) {
  if (!kDebugMode) return;

  debugPrint('Request failed: $error');
  if (stackTrace != null) {
    debugPrint(stackTrace.toString().split('\n').take(5).join('\n'));
  }
}
