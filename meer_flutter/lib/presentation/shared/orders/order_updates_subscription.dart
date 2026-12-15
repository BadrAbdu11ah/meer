import 'dart:async';

import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';

/// Manages a single active [OrderStreamEvent] subscription with bounded
/// exponential-backoff reconnection and microtask-coalesced event delivery.
///
/// Events are coalesced by order ID. The latest event received for each order
/// in a microtask burst is delivered, while events for different orders are
/// preserved.
class OrderUpdatesSubscription {
  OrderUpdatesSubscription({
    required this.watchOrders,
    required this.onOrderUpdate,
    this.maxRetryAttempts = defaultMaxRetryAttempts,
    this.initialRetryDelay = defaultInitialRetryDelay,
    this.maxRetryDelay = defaultMaxRetryDelay,
    this.retryDelayBuilder,
  });

  static const int defaultMaxRetryAttempts = 5;
  static const Duration defaultInitialRetryDelay = Duration(seconds: 1);
  static const Duration defaultMaxRetryDelay = Duration(seconds: 30);

  final Stream<OrderStreamEvent> Function() watchOrders;
  final void Function(Map<int, OrderStreamEvent> eventsByOrderId) onOrderUpdate;
  final int maxRetryAttempts;
  final Duration initialRetryDelay;
  final Duration maxRetryDelay;
  final Duration Function(int attempt)? retryDelayBuilder;

  StreamSubscription<OrderStreamEvent>? _subscription;
  Timer? _retryTimer;
  int _generation = 0;
  int _retryAttempt = 0;
  bool _isActive = false;
  bool _isDisposed = false;
  _PendingOrderUpdateBatch? _pendingBatch;

  bool get isActive => _isActive;
  bool get hasSubscription => _subscription != null;

  void start() {
    if (_isDisposed) return;
    _isActive = true;
    if (_subscription != null || _retryTimer != null) return;
    _retryAttempt = 0;
    _subscribe();
  }

  Future<void> reconnect() async {
    if (_isDisposed) return;
    _isActive = true;
    _retryAttempt = 0;
    _cancelRetryTimer();
    final generation = ++_generation;
    await _cancelSubscription();
    if (_isDisposed || !_isActive || generation != _generation) return;
    _subscribe();
  }

  Future<void> stop() async {
    _isActive = false;
    _pendingBatch = null;
    _generation++;
    _cancelRetryTimer();
    await _cancelSubscription();
  }

  Future<void> dispose() async {
    _isDisposed = true;
    await stop();
  }

  void _subscribe() {
    if (_isDisposed || !_isActive || _subscription != null) return;

    final generation = ++_generation;
    final connectedAt = DateTime.now();

    try {
      final stream = watchOrders();
      if (_isDisposed || !_isActive || generation != _generation) return;

      var terminatedSynchronously = false;
      final subscription = stream.listen(
        (event) {
          if (_isDisposed || !_isActive || generation != _generation) return;
          _retryAttempt = 0;
          _scheduleOrderUpdate(event, generation);
        },
        onError: (Object error, StackTrace stackTrace) {
          terminatedSynchronously = true;
          if (_isDisposed || !_isActive || generation != _generation) return;
          _subscription = null;
          _handleDisconnect(
            error: error,
            connectedAt: connectedAt,
            generation: generation,
          );
        },
        onDone: () {
          terminatedSynchronously = true;
          if (_isDisposed || !_isActive || generation != _generation) return;
          _subscription = null;
          _handleDisconnect(
            connectedAt: connectedAt,
            generation: generation,
          );
        },
        cancelOnError: true,
      );

      if (!terminatedSynchronously &&
          !_isDisposed &&
          _isActive &&
          generation == _generation) {
        _subscription = subscription;
      }
    } catch (error) {
      if (_isDisposed || !_isActive || generation != _generation) return;
      _subscription = null;
      _handleDisconnect(
        error: error,
        connectedAt: connectedAt,
        generation: generation,
      );
    }
  }

  void _scheduleOrderUpdate(OrderStreamEvent event, int generation) {
    var batch = _pendingBatch;

    if (batch == null || batch.generation != generation) {
      final newBatch = _PendingOrderUpdateBatch(generation);
      _pendingBatch = newBatch;
      batch = newBatch;

      // Capture this exact batch. A callback from an old subscription
      // generation must never take or clear events accumulated by a newer one.
      scheduleMicrotask(() {
        if (!identical(_pendingBatch, newBatch)) return;
        _pendingBatch = null;

        if (_isDisposed || !_isActive || generation != _generation) return;
        if (newBatch.eventsByOrderId.isEmpty) return;

        onOrderUpdate(
          Map<int, OrderStreamEvent>.unmodifiable(newBatch.eventsByOrderId),
        );
      });
    }

    final previous = batch.eventsByOrderId[event.orderId];
    if (previous == null ||
        !event.updatedAt.toUtc().isBefore(previous.updatedAt.toUtc())) {
      batch.eventsByOrderId[event.orderId] = event;
    }
  }

  void _handleDisconnect({
    Object? error,
    required DateTime connectedAt,
    required int generation,
  }) {
    if (_isDisposed || !_isActive || generation != _generation) return;

    const nonRetryableAuthCodes = {
      'AUTH_REQUIRED',
      'AUTH_PROFILE_NOT_FOUND',
      'AUTHENTICATION_REQUIRED',
      'AUTH_USER_PROFILE_NOT_FOUND',
    };

    if (error is Failure && nonRetryableAuthCodes.contains(error.code)) {
      return;
    }

    if (DateTime.now().difference(connectedAt) >= maxRetryDelay) {
      _retryAttempt = 0;
    }

    if (_retryAttempt >= maxRetryAttempts) return;

    final delay = _delayForAttempt(_retryAttempt);
    _retryAttempt++;

    _cancelRetryTimer();
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      if (_isDisposed || !_isActive || generation != _generation) return;
      _subscribe();
    });
  }

  Duration _delayForAttempt(int attempt) {
    final builder = retryDelayBuilder;
    if (builder != null) return builder(attempt);

    final multiplier = 1 << attempt.clamp(0, 10);
    final raw = initialRetryDelay * multiplier;
    return raw > maxRetryDelay ? maxRetryDelay : raw;
  }

  void _cancelRetryTimer() {
    _retryTimer?.cancel();
    _retryTimer = null;
  }

  Future<void> _cancelSubscription() async {
    final subscription = _subscription;
    _subscription = null;
    await subscription?.cancel();
  }
}

class _PendingOrderUpdateBatch {
  _PendingOrderUpdateBatch(this.generation);

  final int generation;
  final Map<int, OrderStreamEvent> eventsByOrderId = {};
}
