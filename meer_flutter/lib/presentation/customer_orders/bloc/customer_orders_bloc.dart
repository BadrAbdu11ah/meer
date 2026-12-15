import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:meer_client/meer_client.dart';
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

  int _loadGeneration = 0;
  bool _isActive = false;
  bool _isFetchInProgress = false;
  bool _pendingStreamRefresh = false;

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

    if (_isFetchInProgress && _currentOrders() != null) {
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

    if (_isFetchInProgress) {
      _pendingStreamRefresh = true;
      return;
    }

    await _loadOrders(emit, showLoading: false);
  }

  Future<void> _onDeactivated(
    CustomerOrdersDeactivated event,
    Emitter<CustomerOrdersState> emit,
  ) async {
    _isActive = false;
    _pendingStreamRefresh = false;
    await _updatesSubscription.stop();
  }

  Future<void> _onResumed(
    CustomerOrdersResumed event,
    Emitter<CustomerOrdersState> emit,
  ) async {
    if (!_isActive) return;
    await _updatesSubscription.reconnect();
    if (emit.isDone || !_isActive) return;
    if (_isFetchInProgress) {
      _pendingStreamRefresh = true;
      return;
    }
    await _loadOrders(emit, showLoading: false);
  }

  Future<void> _onStreamRefreshRequested(
    CustomerOrdersStreamRefreshRequested event,
    Emitter<CustomerOrdersState> emit,
  ) async {
    if (!_isActive) return;
    if (_isFetchInProgress) {
      _pendingStreamRefresh = true;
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
    final requestGeneration = ++_loadGeneration;
    _isFetchInProgress = true;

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
      if (emit.isDone || requestGeneration != _loadGeneration) {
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
      if (requestGeneration == _loadGeneration) {
        _isFetchInProgress = false;
        if (_pendingStreamRefresh && _isActive && !emit.isDone) {
          _pendingStreamRefresh = false;
          add(const CustomerOrdersEvent.streamRefreshRequested());
        }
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

    // نجلب القائمة من الخادم في الحالتين (نجح الإلغاء أو فشل)،
    // حتى لا تبقى البطاقة تعرض حالة قديمة، مثل أن تكون الأسرة
    // قبلت الطلب قبل ضغط العميل على الإلغاء.
    final refreshGeneration = ++_loadGeneration;
    _isFetchInProgress = true;

    try {
      final refreshResult = await _orderRepository.getMyCustomerOrders();
      if (emit.isDone) return;

      final latestIds = _currentCancellingIds()..remove(event.orderId);
      final latestIsRefreshing = refreshGeneration == _loadGeneration
          ? false
          : _currentIsRefreshing();

      final cancelMessage = result.fold(
        (failure) => failure.message,
        (_) =>
            '\u062a\u0645 \u0625\u0644\u063a\u0627\u0621 \u0627\u0644\u0637\u0644\u0628 \u0628\u0646\u062c\u0627\u062d.',
      );

      if (refreshGeneration != _loadGeneration) {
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
                  ? '\u062a\u0645 \u0625\u0644\u063a\u0627\u0621 \u0627\u0644\u0637\u0644\u0628\u060c \u0644\u0643\u0646 \u062a\u0639\u0630\u0631 \u062a\u062d\u062f\u064a\u062b \u0627\u0644\u0642\u0627\u0626\u0645\u0629. '
                        '\u064a\u0631\u062c\u0649 \u062a\u062d\u062f\u064a\u062b\u0647\u0627.'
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
      if (refreshGeneration == _loadGeneration) {
        _isFetchInProgress = false;
        if (_pendingStreamRefresh && _isActive && !emit.isDone) {
          _pendingStreamRefresh = false;
          add(const CustomerOrdersEvent.streamRefreshRequested());
        }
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
    _pendingStreamRefresh = false;
    _loadGeneration++;
    await _updatesSubscription.dispose();
    return super.close();
  }
}
