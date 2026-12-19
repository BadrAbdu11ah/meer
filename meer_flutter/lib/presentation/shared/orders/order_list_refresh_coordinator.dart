/// Coordinates fetch generations and deferred stream refreshes
/// for customer and seller order lists.
class OrderListRefreshCoordinator {
  int _generation = 0;
  bool _isFetchInProgress = false;
  bool _pendingStreamRefresh = false;

  bool get isFetchInProgress => _isFetchInProgress;

  /// Starts a new fetch operation and returns its generation.
  ///
  /// Starting a new fetch invalidates responses from older fetches.
  int startFetch() {
    _isFetchInProgress = true;
    return ++_generation;
  }

  /// Returns whether [generation] still represents the latest operation.
  bool isCurrentGeneration(int generation) {
    return generation == _generation;
  }

  /// Marks that a stream-triggered refresh should run after the current fetch.
  ///
  /// Multiple requests are coalesced into one pending refresh.
  void deferStreamRefresh() {
    _pendingStreamRefresh = true;
  }

  /// Clears any pending stream refresh.
  void clearPendingStreamRefresh() {
    _pendingStreamRefresh = false;
  }

  /// Completes the fetch if it still belongs to the current generation.
  ///
  /// Returns true when a deferred stream refresh should be scheduled.
  /// A stale fetch cannot clear the state of a newer fetch.
  bool finishFetch(int generation) {
    if (!isCurrentGeneration(generation)) {
      return false;
    }

    _isFetchInProgress = false;

    final shouldRefresh = _pendingStreamRefresh;
    _pendingStreamRefresh = false;

    return shouldRefresh;
  }

  /// Invalidates all outstanding operations.
  ///
  /// Call when the owning BLoC is closed.
  void invalidate() {
    _generation++;
    _isFetchInProgress = false;
    _pendingStreamRefresh = false;
  }
}
