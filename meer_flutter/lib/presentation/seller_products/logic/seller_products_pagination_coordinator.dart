/// Represents one load-more request and its ownership.
class SellerProductsPageRequest {
  const SellerProductsPageRequest({
    required this.generation,
    required this.requestId,
    required this.offset,
  });

  final int generation;
  final int requestId;
  final int offset;
}

/// Manages pagination state and request ownership
/// for the seller's products list.
class SellerProductsPaginationCoordinator {
  int _nextOffset = 0;
  int _listGeneration = 0;
  int _loadMoreRequestId = 0;
  bool _isLoadingMore = false;

  int get nextOffset => _nextOffset;

  int get generation => _listGeneration;

  bool get isLoadingMore => _isLoadingMore;

  /// Invalidates all previous pagination requests
  /// and resets pagination to the first page.
  int invalidate() {
    _listGeneration++;
    _loadMoreRequestId++;

    _nextOffset = 0;
    _isLoadingMore = false;

    return _listGeneration;
  }

  /// Checks whether a first-page request belongs
  /// to the current list generation.
  bool isCurrentListRequest(int generation) {
    return generation == _listGeneration;
  }

  /// Starts a load-more request if pagination allows it.
  ///
  /// Returns null when another request is active,
  /// there are no more pages, or the state is already loading.
  SellerProductsPageRequest? beginLoadMore({
    required bool hasMore,
    required bool stateIsLoadingMore,
  }) {
    if (!hasMore || stateIsLoadingMore || _isLoadingMore) {
      return null;
    }

    _isLoadingMore = true;

    return SellerProductsPageRequest(
      generation: _listGeneration,
      requestId: ++_loadMoreRequestId,
      offset: _nextOffset,
    );
  }

  /// Checks whether the request still owns the current pagination state.
  bool ownsLoadMoreRequest(SellerProductsPageRequest request) {
    return request.generation == _listGeneration &&
        request.requestId == _loadMoreRequestId;
  }

  /// Updates the offset after a successful page response.
  void updateNextOffset(int offset) {
    _nextOffset = offset;
  }

  /// Releases the loading lock only if this request
  /// still owns the current pagination state.
  void completeLoadMore(SellerProductsPageRequest request) {
    if (!ownsLoadMoreRequest(request)) return;

    _isLoadingMore = false;
  }
}
