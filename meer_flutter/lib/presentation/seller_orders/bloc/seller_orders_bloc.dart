import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/shared/orders/order_updates_subscription.dart';
import 'package:meer_flutter/repository/order_repository.dart';

part 'seller_orders_event.dart';
part 'seller_orders_state.dart';
part 'seller_orders_bloc.freezed.dart';

enum _SellerOrderAction {
  accept,
  reject,
  markReady,
  markCompleted,
}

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

  int _loadGeneration = 0;
  bool _isFetchInProgress = false;
  bool _pendingStreamRefresh = false;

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
    if (_isFetchInProgress && _currentOrders() != null) {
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
    if (_isFetchInProgress) {
      _pendingStreamRefresh = true;
      return;
    }
    await _loadOrders(emit, showLoading: false);
  }

  Future<void> _onStreamRefreshRequested(
    SellerOrdersStreamRefreshRequested event,
    Emitter<SellerOrdersState> emit,
  ) async {
    if (_isFetchInProgress) {
      _pendingStreamRefresh = true;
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
    final requestGeneration = ++_loadGeneration;
    _isFetchInProgress = true;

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
      if (emit.isDone || requestGeneration != _loadGeneration) {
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
      if (requestGeneration == _loadGeneration) {
        _isFetchInProgress = false;
        if (_pendingStreamRefresh && !isClosed && !emit.isDone) {
          _pendingStreamRefresh = false;
          add(const SellerOrdersEvent.streamRefreshRequested());
        }
      }
    }
  }

  Future<void> _onAcceptRequested(
    SellerOrderAcceptRequested event,
    Emitter<SellerOrdersState> emit,
  ) async {
    await _performAction(
      event.orderId,
      _SellerOrderAction.accept,
      emit,
    );
  }

  Future<void> _onRejectRequested(
    SellerOrderRejectRequested event,
    Emitter<SellerOrdersState> emit,
  ) async {
    await _performAction(
      event.orderId,
      _SellerOrderAction.reject,
      emit,
    );
  }

  Future<void> _onMarkReadyRequested(
    SellerOrderMarkReadyRequested event,
    Emitter<SellerOrdersState> emit,
  ) async {
    await _performAction(
      event.orderId,
      _SellerOrderAction.markReady,
      emit,
    );
  }

  Future<void> _onMarkCompletedRequested(
    SellerOrderMarkCompletedRequested event,
    Emitter<SellerOrdersState> emit,
  ) async {
    await _performAction(
      event.orderId,
      _SellerOrderAction.markCompleted,
      emit,
    );
  }

  Future<void> _performAction(
    int orderId,
    _SellerOrderAction action,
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

    final result = switch (action) {
      _SellerOrderAction.accept => await _orderRepository.acceptMyOrder(
        orderId,
      ),
      _SellerOrderAction.reject => await _orderRepository.rejectMyOrder(
        orderId,
      ),
      _SellerOrderAction.markReady => await _orderRepository.markMyOrderReady(
        orderId,
      ),
      _SellerOrderAction.markCompleted =>
        await _orderRepository.markMyOrderCompleted(orderId),
    };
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
        final refreshGeneration = ++_loadGeneration;
        _isFetchInProgress = true;

        try {
          final refreshed = await _orderRepository.getMySellerOrders();
          if (emit.isDone) return;

          final latestUpdatingIds = _currentUpdatingIds()..remove(orderId);
          final latestIsRefreshing = refreshGeneration == _loadGeneration
              ? false
              : _currentIsRefreshing();

          final successMessage = switch (action) {
            _SellerOrderAction.accept => 'تم قبول الطلب.',
            _SellerOrderAction.reject => 'تم رفض الطلب.',
            _SellerOrderAction.markReady => 'تم تأكيد جاهزية الطلب.',
            _SellerOrderAction.markCompleted => 'تم تأكيد تسليم الطلب للمشتري.',
          };

          if (refreshGeneration != _loadGeneration) {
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
          if (refreshGeneration == _loadGeneration) {
            _isFetchInProgress = false;
            if (_pendingStreamRefresh && !isClosed && !emit.isDone) {
              _pendingStreamRefresh = false;
              add(const SellerOrdersEvent.streamRefreshRequested());
            }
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
    _pendingStreamRefresh = false;
    _loadGeneration++;
    await _updatesSubscription.dispose();
    return super.close();
  }
}
