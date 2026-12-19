import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/shared/orders/order_action.dart';
import 'package:meer_flutter/presentation/shared/orders/order_list_refresh_coordinator.dart';
import 'package:meer_flutter/presentation/shared/orders/order_updates_subscription.dart';
import 'package:meer_flutter/repository/order_repository.dart';

part 'seller_orders_event.dart';
part 'seller_orders_state.dart';
part 'seller_orders_bloc.freezed.dart';

class SellerOrdersBloc extends Bloc<SellerOrdersEvent, SellerOrdersState> {
  SellerOrdersBloc(
    this._orderRepository, {
    Duration Function(int attempt)? streamRetryDelayBuilder,
  }) : super(const SellerOrdersState.initial()) {
    _updatesSubscription = OrderUpdatesSubscription(
      watchOrders: _orderRepository.watchMyOrderUpdates,
      onOrderUpdate: _handleStreamOrderUpdate,
      retryDelayBuilder: streamRetryDelayBuilder,
    );

    on<SellerOrdersLoadRequested>(_onLoadRequested);
    on<SellerOrdersRefreshRequested>(_onRefreshRequested);
    on<SellerOrdersResumed>(_onResumed);
    on<SellerOrdersStreamRefreshRequested>(_onStreamRefreshRequested);
    on<SellerOrderAcceptRequested>(_onAcceptRequested);
    on<SellerOrderRejectRequested>(_onRejectRequested);
    on<SellerOrderMarkReadyRequested>(_onMarkReadyRequested);
    on<SellerOrderMarkCompletedRequested>(
      _onMarkCompletedRequested,
    );
    on<SellerOrdersMessageCleared>(_onMessageCleared);
  }

  final OrderRepository _orderRepository;
  late final OrderUpdatesSubscription _updatesSubscription;

  final OrderListRefreshCoordinator _refreshCoordinator =
      OrderListRefreshCoordinator();

  void _handleStreamOrderUpdate(Map<int, OrderStreamEvent> _) {
    if (isClosed) return;
    add(const SellerOrdersEvent.streamRefreshRequested());
  }

  Future<void> _onLoadRequested(
    SellerOrdersLoadRequested event,
    Emitter<SellerOrdersState> emit,
  ) async {
    _updatesSubscription.start();
    await _loadOrders(emit, showLoading: true);
  }

  Future<void> _onRefreshRequested(
    SellerOrdersRefreshRequested event,
    Emitter<SellerOrdersState> emit,
  ) async {
    _updatesSubscription.start();
    if (_refreshCoordinator.isFetchInProgress && _currentOrders() != null) {
      return;
    }
    await _loadOrders(emit, showLoading: false);
  }

  Future<void> _onResumed(
    SellerOrdersResumed event,
    Emitter<SellerOrdersState> emit,
  ) async {
    await _updatesSubscription.reconnect();
    if (emit.isDone) return;
    if (_refreshCoordinator.isFetchInProgress) {
      _refreshCoordinator.deferStreamRefresh();
      return;
    }
    await _loadOrders(emit, showLoading: false);
  }

  Future<void> _onStreamRefreshRequested(
    SellerOrdersStreamRefreshRequested event,
    Emitter<SellerOrdersState> emit,
  ) async {
    if (_refreshCoordinator.isFetchInProgress) {
      _refreshCoordinator.deferStreamRefresh();
      return;
    }
    await _loadOrders(emit, showLoading: false);
  }

  Future<void> _loadOrders(
    Emitter<SellerOrdersState> emit, {
    required bool showLoading,
  }) async {
    final previousOrders = _currentOrders();
    final preserveExisting = !showLoading && previousOrders != null;
    final requestGeneration = _refreshCoordinator.startFetch();

    if (preserveExisting) {
      emit(
        SellerOrdersState.loaded(
          orders: previousOrders,
          updatingOrderIds: _currentUpdatingIds(),
          isRefreshing: true,
        ),
      );
    } else {
      emit(const SellerOrdersState.loading());
    }

    try {
      final result = await _orderRepository.getMySellerOrders();
      if (emit.isDone ||
          !_refreshCoordinator.isCurrentGeneration(requestGeneration)) {
        return;
      }

      result.fold(
        (failure) {
          if (!preserveExisting) {
            emit(SellerOrdersState.error(failure.message));
            return;
          }

          emit(
            SellerOrdersState.loaded(
              orders: _currentOrders() ?? previousOrders,
              updatingOrderIds: _currentUpdatingIds(),
              isRefreshing: false,
              message: failure.message,
            ),
          );
        },
        (orders) {
          emit(
            SellerOrdersState.loaded(
              orders: orders,
              updatingOrderIds: _currentUpdatingIds(),
              isRefreshing: false,
            ),
          );
        },
      );
    } finally {
      final shouldRefresh = _refreshCoordinator.finishFetch(requestGeneration);

      if (shouldRefresh && !isClosed && !emit.isDone) {
        add(const SellerOrdersEvent.streamRefreshRequested());
      }
    }
  }

  Future<void> _onAcceptRequested(
    SellerOrderAcceptRequested event,
    Emitter<SellerOrdersState> emit,
  ) async {
    await _performAction(
      event.orderId,
      OrderAction.accept,
      emit,
    );
  }

  Future<void> _onRejectRequested(
    SellerOrderRejectRequested event,
    Emitter<SellerOrdersState> emit,
  ) async {
    await _performAction(
      event.orderId,
      OrderAction.reject,
      emit,
    );
  }

  Future<void> _onMarkReadyRequested(
    SellerOrderMarkReadyRequested event,
    Emitter<SellerOrdersState> emit,
  ) async {
    await _performAction(
      event.orderId,
      OrderAction.markReady,
      emit,
    );
  }

  Future<void> _onMarkCompletedRequested(
    SellerOrderMarkCompletedRequested event,
    Emitter<SellerOrdersState> emit,
  ) async {
    await _performAction(
      event.orderId,
      OrderAction.markCompleted,
      emit,
    );
  }

  Future<void> _performAction(
    int orderId,
    OrderAction action,
    Emitter<SellerOrdersState> emit,
  ) async {
    final currentOrders = _currentOrders();

    if (currentOrders == null) return;

    final currentUpdatingIds = _currentUpdatingIds();

    if (currentUpdatingIds.contains(orderId)) return;

    final orderExists = currentOrders.any(
      (presentation) => presentation.order.id == orderId,
    );

    if (!orderExists) return;

    emit(
      SellerOrdersState.loaded(
        orders: currentOrders,
        updatingOrderIds: {
          ...currentUpdatingIds,
          orderId,
        },
        isRefreshing: _currentIsRefreshing(),
      ),
    );

    final result = await action.execute(
      repository: _orderRepository,
      orderId: orderId,
    );

    if (emit.isDone) return;

    await result.fold<Future<void>>(
      (failure) async {
        final latestOrders = _currentOrders() ?? currentOrders;
        final latestUpdatingIds = _currentUpdatingIds()..remove(orderId);

        emit(
          SellerOrdersState.loaded(
            orders: latestOrders,
            updatingOrderIds: latestUpdatingIds,
            isRefreshing: _currentIsRefreshing(),
            message: failure.message,
          ),
        );
      },
      (_) async {
        final refreshGeneration = _refreshCoordinator.startFetch();

        try {
          final refreshed = await _orderRepository.getMySellerOrders();
          if (emit.isDone) return;

          final latestUpdatingIds = _currentUpdatingIds()..remove(orderId);
          final isLatestRefresh = _refreshCoordinator.isCurrentGeneration(
            refreshGeneration,
          );

          final latestIsRefreshing = isLatestRefresh
              ? false
              : _currentIsRefreshing();

          final successMessage = action.successMessage;

          if (!isLatestRefresh) {
            emit(
              SellerOrdersState.loaded(
                orders: _currentOrders() ?? currentOrders,
                updatingOrderIds: latestUpdatingIds,
                isRefreshing: latestIsRefreshing,
                message: successMessage,
              ),
            );
            return;
          }

          refreshed.fold(
            (failure) {
              final latestOrders = _currentOrders() ?? currentOrders;

              emit(
                SellerOrdersState.loaded(
                  orders: latestOrders,
                  updatingOrderIds: latestUpdatingIds,
                  isRefreshing: false,
                  message:
                      'تم تحديث الطلب، لكن تعذر تحديث القائمة: '
                      '${failure.message}',
                ),
              );
            },
            (orders) {
              emit(
                SellerOrdersState.loaded(
                  orders: orders,
                  updatingOrderIds: latestUpdatingIds,
                  isRefreshing: false,
                  message: successMessage,
                ),
              );
            },
          );
        } finally {
          final shouldRefresh = _refreshCoordinator.finishFetch(
            refreshGeneration,
          );

          if (shouldRefresh && !isClosed && !emit.isDone) {
            add(const SellerOrdersEvent.streamRefreshRequested());
          }
        }
      },
    );
  }

  void _onMessageCleared(
    SellerOrdersMessageCleared event,
    Emitter<SellerOrdersState> emit,
  ) {
    final current = state;
    if (current is SellerOrdersLoaded) {
      emit(current.copyWith(message: null));
    }
  }

  List<OrderPresentation>? _currentOrders() {
    return switch (state) {
      final SellerOrdersLoaded loaded => loaded.orders,
      _ => null,
    };
  }

  Set<int> _currentUpdatingIds() {
    return switch (state) {
      final SellerOrdersLoaded loaded => Set<int>.from(
        loaded.updatingOrderIds,
      ),
      _ => <int>{},
    };
  }

  bool _currentIsRefreshing() {
    return switch (state) {
      final SellerOrdersLoaded loaded => loaded.isRefreshing,
      _ => false,
    };
  }

  @override
  Future<void> close() async {
    _refreshCoordinator.invalidate();
    await _updatesSubscription.dispose();
    return super.close();
  }
}
