import 'package:meer_client/meer_client.dart';

/// Coordinates order-details fetches, actions, and pending refresh requests.
class OrderDetailsRefreshCoordinator {
  bool _isFetchInProgress = false;
  bool _isActionInProgress = false;
  bool _pendingManualRefresh = false;

  OrderStreamEvent? _pendingStreamEvent;

  bool get isFetchInProgress => _isFetchInProgress;

  bool get isActionInProgress => _isActionInProgress;

  bool get hasOperationInProgress => _isFetchInProgress || _isActionInProgress;

  OrderStreamEvent? get pendingStreamEvent => _pendingStreamEvent;

  void startFetch() {
    _isFetchInProgress = true;
  }

  void finishFetch() {
    _isFetchInProgress = false;
  }

  void startAction() {
    _isActionInProgress = true;
  }

  void finishAction() {
    _isActionInProgress = false;
  }

  void requestManualRefresh() {
    _pendingManualRefresh = true;
  }

  void clearPendingManualRefresh() {
    _pendingManualRefresh = false;
  }

  void rememberStreamEvent(OrderStreamEvent event) {
    final pending = _pendingStreamEvent;

    if (pending == null ||
        !event.updatedAt.toUtc().isBefore(pending.updatedAt.toUtc())) {
      _pendingStreamEvent = event;
    }
  }

  void clearPendingStreamEvent() {
    _pendingStreamEvent = null;
  }

  /// Returns whether a refresh is needed and consumes pending requests.
  ///
  /// Events belonging to a different order are ignored.
  /// A manual refresh is preserved regardless of stream-event status.
  bool consumePendingRefresh({
    required int? orderId,
    required String? currentStatus,
  }) {
    final event = _pendingStreamEvent;

    final streamRefreshNeeded =
        event != null &&
        event.orderId == orderId &&
        (currentStatus == null || currentStatus != event.status);

    final shouldRefresh = streamRefreshNeeded || _pendingManualRefresh;

    _pendingStreamEvent = null;
    _pendingManualRefresh = false;

    return shouldRefresh;
  }

  void clearPendingRequests() {
    _pendingStreamEvent = null;
    _pendingManualRefresh = false;
  }
}
