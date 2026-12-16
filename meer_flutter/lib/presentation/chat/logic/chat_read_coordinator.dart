import 'dart:async';

class ChatReadRequest {
  const ChatReadRequest({
    required this.orderId,
    required this.generation,
  });

  final int orderId;
  final int generation;

  @override
  bool operator ==(Object other) {
    return other is ChatReadRequest &&
        other.orderId == orderId &&
        other.generation == generation;
  }

  @override
  int get hashCode => Object.hash(orderId, generation);
}

typedef ChatReadRequestCallback = void Function(ChatReadRequest request);

class ChatReadCoordinator {
  ChatReadCoordinator({
    required this.onRequestReady,
    this.throttleDuration = const Duration(milliseconds: 500),
  }) {
    if (throttleDuration.isNegative) {
      throw ArgumentError.value(
        throttleDuration,
        'throttleDuration',
        'Must not be negative.',
      );
    }
  }

  final ChatReadRequestCallback onRequestReady;
  final Duration throttleDuration;

  Timer? _timer;

  ChatReadRequest? _scheduledRequest;
  ChatReadRequest? _dispatchedRequest;
  ChatReadRequest? _pendingRequest;

  bool _isRequestInFlight = false;
  bool _isDisposed = false;

  /// Schedules a read request using the configured throttle duration.
  ///
  /// Requests during the same throttle window are coalesced.
  /// The latest orderId and generation are retained.
  void schedule({
    required int orderId,
    required int generation,
  }) {
    if (_isDisposed) return;

    final request = ChatReadRequest(
      orderId: orderId,
      generation: generation,
    );

    if (_isRequestInFlight || _dispatchedRequest != null) {
      _pendingRequest = request;
      return;
    }

    if (_timer?.isActive == true) {
      _scheduledRequest = request;
      return;
    }

    _scheduledRequest = request;

    _timer = Timer(throttleDuration, _dispatchScheduledRequest);
  }

  /// Confirms that a dispatched timer event is still valid.
  ///
  /// Returns false when the request was cancelled or is outdated.
  bool acceptScheduledRequest({
    required int orderId,
    required int generation,
  }) {
    if (_isDisposed) return false;

    final dispatched = _dispatchedRequest;

    if (dispatched == null ||
        dispatched.orderId != orderId ||
        dispatched.generation != generation) {
      return false;
    }

    _dispatchedRequest = null;
    return true;
  }

  /// Starts a read request.
  ///
  /// Returns false when another request is already running.
  /// In that case, the new request is retained as pending.
  bool tryStartRequest({
    required int orderId,
    required int generation,
  }) {
    if (_isDisposed) return false;

    final request = ChatReadRequest(
      orderId: orderId,
      generation: generation,
    );

    if (_isRequestInFlight) {
      _pendingRequest = request;
      return false;
    }

    _isRequestInFlight = true;
    return true;
  }

  /// Marks the active request as completed and schedules
  /// the latest pending request, if one exists.
  void completeRequest() {
    if (!_isRequestInFlight) return;

    _isRequestInFlight = false;

    if (_isDisposed) {
      _pendingRequest = null;
      return;
    }

    final pending = _pendingRequest;
    _pendingRequest = null;

    if (pending == null) return;

    schedule(
      orderId: pending.orderId,
      generation: pending.generation,
    );
  }

  /// Cancels scheduled and pending requests.
  ///
  /// An active asynchronous request is not reset or cancelled.
  void cancel() {
    _timer?.cancel();
    _timer = null;

    _scheduledRequest = null;
    _dispatchedRequest = null;
    _pendingRequest = null;
  }

  /// Disposes the coordinator.
  void dispose() {
    if (_isDisposed) return;

    cancel();
    _isDisposed = true;
  }

  void _dispatchScheduledRequest() {
    _timer = null;

    if (_isDisposed) return;

    final request = _scheduledRequest;
    _scheduledRequest = null;

    if (request == null) return;

    _dispatchedRequest = request;
    onRequestReady(request);
  }
}
