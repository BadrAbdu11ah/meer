import 'dart:async';

import 'package:meer_client/meer_client.dart';

typedef ChatStreamEventHandler =
    void Function(ChatStreamEvent event, int generation);

typedef ChatStreamErrorHandler =
    void Function(Object error, StackTrace stackTrace, int generation);

class ChatStreamCoordinator {
  StreamSubscription<ChatStreamEvent>? _subscription;

  Future<void> _pendingCancellation = Future<void>.value();

  int _generation = 0;
  bool _isDisposed = false;

  int get generation => _generation;

  bool isCurrent(int generation) {
    return !_isDisposed && generation == _generation;
  }

  /// Subscribes to a conversation stream and returns its generation.
  ///
  /// The stream factory is used to capture synchronous errors
  /// thrown while obtaining the stream.
  int subscribe({
    required Stream<ChatStreamEvent> Function() createStream,
    required ChatStreamEventHandler onEvent,
    required ChatStreamErrorHandler onError,
  }) {
    if (_isDisposed) {
      throw StateError('ChatStreamCoordinator is disposed.');
    }

    if (_subscription != null) {
      throw StateError(
        'Cancel the current subscription before creating a new one.',
      );
    }

    final generation = ++_generation;

    try {
      final stream = createStream();

      _subscription = stream.listen(
        (event) {
          if (!isCurrent(generation)) return;

          onEvent(event, generation);
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!isCurrent(generation)) return;

          onError(error, stackTrace, generation);
        },
      );
    } catch (error, stackTrace) {
      if (isCurrent(generation)) {
        onError(error, stackTrace, generation);
      }
    }

    return generation;
  }

  /// Invalidates the current generation immediately and cancels
  /// the subscription. Cancellation operations are serialized.
  Future<void> cancel() {
    _generation++;
    return _cancelCurrentSubscription();
  }

  /// Invalidates the current generation and disposes the coordinator.
  Future<void> dispose() {
    if (_isDisposed) return _pendingCancellation;

    _isDisposed = true;
    _generation++;

    return _cancelCurrentSubscription();
  }

  Future<void> _cancelCurrentSubscription() {
    final subscription = _subscription;
    _subscription = null;

    if (subscription == null) {
      return _pendingCancellation;
    }

    _pendingCancellation = _pendingCancellation
        .catchError((Object _) {})
        .then((_) => subscription.cancel());

    return _pendingCancellation;
  }
}
