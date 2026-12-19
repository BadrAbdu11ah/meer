import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/shared/orders/order_list_refresh_coordinator.dart';
import 'package:meer_flutter/presentation/shared/orders/order_updates_subscription.dart';
import 'package:meer_flutter/repository/order_repository.dart';

part 'customer_orders_event.dart';
part 'customer_orders_state.dart';
part 'customer_orders_bloc.freezed.dart';

class CustomerOrdersBloc
    extends Bloc<CustomerOrdersEvent, CustomerOrdersState> {
  CustomerOrdersBloc(
    this._orderRepository, {
    Duration Function(int attempt)? streamRetryDelayBuilder,
  }) : super(const CustomerOrdersState.initial()) {
    _updatesSubscription = OrderUpdatesSubscription(
      watchOrders: _orderRepository.watchMyOrderUpdates,
      onOrderUpdate: _handleStreamOrderUpdate,
      retryDelayBuilder: streamRetryDelayBuilder,
    );

    on<CustomerOrdersLoadRequested>(_onLoadRequested);
    on<CustomerOrdersRefreshRequested>(_onRefreshRequested);
    on<CustomerOrdersActivated>(_onActivated);
    on<CustomerOrdersDeactivated>(_onDeactivated);
    on<CustomerOrdersResumed>(_onResumed);
    on<CustomerOrdersStreamRefreshRequested>(_onStreamRefreshRequested);
    on<CustomerOrderCancelRequested>(_onCancelRequested);
    on<CustomerOrdersMessageCleared>(_onMessageCleared);
  }

  final OrderRepository _orderRepository;
  late final OrderUpdatesSubscription _updatesSubscription;

  bool _isActive = false;

  final OrderListRefreshCoordinator _refreshCoordinator =
      OrderListRefreshCoordinator();

  void _handleStreamOrderUpdate(Map<int, OrderStreamEvent> _) {
    if (isClosed || !_isActive) return;
    add(const CustomerOrdersEvent.streamRefreshRequested());
  }

  Future<void> _onLoadRequested(
    CustomerOrdersLoadRequested event,
    Emitter<CustomerOrdersState> emit,
  ) async {
    _isActive = true;
    _updatesSubscription.start();
    await _loadOrders(emit, showLoading: true);
  }

  Future<void> _onRefreshRequested(
    CustomerOrdersRefreshRequested event,
    Emitter<CustomerOrdersState> emit,
  ) async {
    if (_isActive) {
      _updatesSubscription.start();
    }

    if (_refreshCoordinator.isFetchInProgress && _currentOrders() != null) {
      return;
    }

    await _loadOrders(emit, showLoading: false);
  }

  Future<void> _onActivated(
    CustomerOrdersActivated event,
    Emitter<CustomerOrdersState> emit,
  ) async {
    if (_isActive) return;

    _isActive = true;
    await _updatesSubscription.reconnect();

    if (emit.isDone || !_isActive) return;

    if (_refreshCoordinator.isFetchInProgress) {
      _refreshCoordinator.deferStreamRefresh();
      return;
    }

    await _loadOrders(emit, showLoading: false);
  }

  Future<void> _onDeactivated(
    CustomerOrdersDeactivated event,
    Emitter<CustomerOrdersState> emit,
  ) async {
    _isActive = false;
    _refreshCoordinator.clearPendingStreamRefresh();
    await _updatesSubscription.stop();
  }

  Future<void> _onResumed(
    CustomerOrdersResumed event,
    Emitter<CustomerOrdersState> emit,
  ) async {
    if (!_isActive) return;
    await _updatesSubscription.reconnect();
    if (emit.isDone || !_isActive) return;
    if (_refreshCoordinator.isFetchInProgress) {
      _refreshCoordinator.deferStreamRefresh();
      return;
    }
    await _loadOrders(emit, showLoading: false);
  }

  Future<void> _onStreamRefreshRequested(
    CustomerOrdersStreamRefreshRequested event,
    Emitter<CustomerOrdersState> emit,
  ) async {
    if (!_isActive) return;
    if (_refreshCoordinator.isFetchInProgress) {
      _refreshCoordinator.deferStreamRefresh();
      return;
    }
    await _loadOrders(emit, showLoading: false);
  }

  Future<void> _loadOrders(
    Emitter<CustomerOrdersState> emit, {
    required bool showLoading,
  }) async {
    final previousOrders = _currentOrders();
    final preserveExisting = !showLoading && previousOrders != null;
    final requestGeneration = _refreshCoordinator.startFetch();

    if (preserveExisting) {
      emit(
        CustomerOrdersState.loaded(
          orders: previousOrders,
          cancellingOrderIds: _currentCancellingIds(),
          isRefreshing: true,
        ),
      );
    } else {
      emit(const CustomerOrdersState.loading());
    }

    try {
      final result = await _orderRepository.getMyCustomerOrders();
      if (emit.isDone ||
          !_refreshCoordinator.isCurrentGeneration(requestGeneration)) {
        return;
      }

      result.fold(
        (failure) {
          if (preserveExisting) {
            emit(
              CustomerOrdersState.loaded(
                orders: _currentOrders() ?? previousOrders,
                cancellingOrderIds: _currentCancellingIds(),
                isRefreshing: false,
                message: failure.message,
              ),
            );
            return;
          }

          emit(CustomerOrdersState.error(failure.message));
        },
        (orders) {
          emit(
            CustomerOrdersState.loaded(
              orders: orders,
              cancellingOrderIds: _currentCancellingIds(),
              isRefreshing: false,
            ),
          );
        },
      );
    } finally {
      final shouldRefresh = _refreshCoordinator.finishFetch(requestGeneration);

      if (shouldRefresh && _isActive && !emit.isDone) {
        add(const CustomerOrdersEvent.streamRefreshRequested());
      }
    }
  }

  Future<void> _onCancelRequested(
    CustomerOrderCancelRequested event,
    Emitter<CustomerOrdersState> emit,
  ) async {
    final orders = _currentOrders();

    if (orders == null) return;

    // لا نسمح بإلغاء طلب غير موجود أو بدأ تجهيزه.
    final orderExists = orders.any(
      (presentation) =>
          presentation.order.id == event.orderId &&
          presentation.order.status == 'pending',
    );

    if (!orderExists) return;

    final cancellingIds = _currentCancellingIds();

    // منع تكرار عملية الإلغاء للطلب نفسه.
    if (cancellingIds.contains(event.orderId)) return;

    cancellingIds.add(event.orderId);

    emit(
      CustomerOrdersState.loaded(
        orders: orders,
        cancellingOrderIds: cancellingIds,
        isRefreshing: _currentIsRefreshing(),
      ),
    );

    final result = await _orderRepository.cancelMyOrder(
      event.orderId,
    );

    if (emit.isDone) return;

    // نحدّث القائمة سواء نجح الإلغاء أو فشل؛
    // حتى لا تبقى البطاقة تعرض حالة قديمة.
    // فقد تكون الأسرة قبلت الطلب قبل أن يضغط العميل على الإلغاء.
    final refreshGeneration = _refreshCoordinator.startFetch();

    try {
      final refreshResult = await _orderRepository.getMyCustomerOrders();

      if (emit.isDone) return;

      final latestIds = _currentCancellingIds()..remove(event.orderId);

      final isLatestRefresh = _refreshCoordinator.isCurrentGeneration(
        refreshGeneration,
      );

      final latestIsRefreshing = isLatestRefresh
          ? false
          : _currentIsRefreshing();

      final cancelMessage = result.fold(
        (failure) => failure.message,
        (_) => 'تم إلغاء الطلب بنجاح.',
      );

      if (!isLatestRefresh) {
        emit(
          CustomerOrdersState.loaded(
            orders: _currentOrders() ?? orders,
            cancellingOrderIds: latestIds,
            isRefreshing: latestIsRefreshing,
            message: cancelMessage,
          ),
        );
        return;
      }

      refreshResult.fold(
        (failure) {
          emit(
            CustomerOrdersState.loaded(
              orders: _currentOrders() ?? orders,
              cancellingOrderIds: latestIds,
              isRefreshing: false,
              message: result.isRight()
                  ? 'تم إلغاء الطلب، لكن تعذر تحديث القائمة. '
                        'يرجى تحديثها.'
                  : cancelMessage,
            ),
          );
        },
        (updatedOrders) {
          emit(
            CustomerOrdersState.loaded(
              orders: updatedOrders,
              cancellingOrderIds: latestIds,
              isRefreshing: false,
              message: cancelMessage,
            ),
          );
        },
      );
    } finally {
      final shouldRefresh = _refreshCoordinator.finishFetch(
        refreshGeneration,
      );

      if (shouldRefresh && _isActive && !emit.isDone) {
        add(const CustomerOrdersEvent.streamRefreshRequested());
      }
    }
  }

  void _onMessageCleared(
    CustomerOrdersMessageCleared event,
    Emitter<CustomerOrdersState> emit,
  ) {
    final current = state;
    if (current is CustomerOrdersLoaded) {
      emit(current.copyWith(message: null));
    }
  }

  List<OrderPresentation>? _currentOrders() {
    return switch (state) {
      final CustomerOrdersLoaded loaded => loaded.orders,
      _ => null,
    };
  }

  Set<int> _currentCancellingIds() {
    return switch (state) {
      final CustomerOrdersLoaded loaded => Set<int>.from(
        loaded.cancellingOrderIds,
      ),
      _ => <int>{},
    };
  }

  bool _currentIsRefreshing() {
    return switch (state) {
      final CustomerOrdersLoaded loaded => loaded.isRefreshing,
      _ => false,
    };
  }

  @override
  Future<void> close() async {
    _isActive = false;
    _refreshCoordinator.invalidate();
    await _updatesSubscription.dispose();
    return super.close();
  }
}
