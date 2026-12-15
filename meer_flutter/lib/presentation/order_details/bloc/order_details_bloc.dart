import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/order_details/logic/order_details_action.dart';
import 'package:meer_flutter/presentation/order_details/logic/order_details_refresh_coordinator.dart';
import 'package:meer_flutter/presentation/shared/orders/order_updates_subscription.dart';
import 'package:meer_flutter/repository/order_repository.dart';

part 'order_details_event.dart';
part 'order_details_state.dart';
part 'order_details_bloc.freezed.dart';

class OrderDetailsBloc extends Bloc<OrderDetailsEvent, OrderDetailsState> {
  OrderDetailsBloc(
    this._orderRepository, {
    Duration Function(int attempt)? streamRetryDelayBuilder,
  }) : super(const OrderDetailsState.initial()) {
    _updatesSubscription = OrderUpdatesSubscription(
      watchOrders: _orderRepository.watchMyOrderUpdates,
      onOrderUpdate: _handleStreamOrderUpdate,
      retryDelayBuilder: streamRetryDelayBuilder,
    );

    on<OrderDetailsLoadRequested>(_onLoadRequested);
    on<OrderDetailsRefreshRequested>(_onRefreshRequested);
    on<OrderDetailsStreamRefreshRequested>(_onStreamRefreshRequested);

    on<OrderDetailsCancelRequested>(
      (event, emit) => _performAction(OrderDetailsAction.cancel, emit),
    );
    on<OrderDetailsAcceptRequested>(
      (event, emit) => _performAction(OrderDetailsAction.accept, emit),
    );
    on<OrderDetailsRejectRequested>(
      (event, emit) => _performAction(OrderDetailsAction.reject, emit),
    );
    on<OrderDetailsMarkReadyRequested>(
      (event, emit) => _performAction(OrderDetailsAction.markReady, emit),
    );
    on<OrderDetailsMarkCompletedRequested>(
      (event, emit) => _performAction(OrderDetailsAction.markCompleted, emit),
    );

    on<OrderDetailsMessageCleared>(_onMessageCleared);
  }

  final OrderRepository _orderRepository;
  late final OrderUpdatesSubscription _updatesSubscription;
  final OrderDetailsRefreshCoordinator _refreshCoordinator =
      OrderDetailsRefreshCoordinator();

  int? _orderId;
  bool? _isSellerView;

  /// Invalidates responses when this BLoC is closed or its request context
  /// changes. Fetch guards prevent concurrent requests for the same details.
  int _loadGeneration = 0;
  int _contextGeneration = 0;

  void _handleStreamOrderUpdate(
    Map<int, OrderStreamEvent> eventsByOrderId,
  ) {
    final orderId = _orderId;
    if (isClosed || orderId == null) return;

    final event = eventsByOrderId[orderId];
    if (event == null) return;

    _refreshCoordinator.rememberStreamEvent(event);
    add(const OrderDetailsEvent.streamRefreshRequested());
  }

  Future<void> _onLoadRequested(
    OrderDetailsLoadRequested event,
    Emitter<OrderDetailsState> emit,
  ) async {
    final contextChanged =
        _orderId != event.orderId || _isSellerView != event.isSellerView;

    if (contextChanged) {
      _contextGeneration++;
      _refreshCoordinator.clearPendingStreamEvent();
    }
    _orderId = event.orderId;
    _isSellerView = event.isSellerView;
    _updatesSubscription.start();

    if (_refreshCoordinator.hasOperationInProgress) {
      _refreshCoordinator.requestManualRefresh();
      return;
    }

    await _loadOrder(emit, showLoading: true);
  }

  Future<void> _onRefreshRequested(
    OrderDetailsRefreshRequested event,
    Emitter<OrderDetailsState> emit,
  ) async {
    if (_refreshCoordinator.hasOperationInProgress) {
      _refreshCoordinator.requestManualRefresh();
      return;
    }

    await _loadOrder(emit, showLoading: false);
  }

  Future<void> _onStreamRefreshRequested(
    OrderDetailsStreamRefreshRequested event,
    Emitter<OrderDetailsState> emit,
  ) async {
    final pendingEvent = _refreshCoordinator.pendingStreamEvent;
    if (pendingEvent == null) return;
    if (pendingEvent.orderId != _orderId) {
      _refreshCoordinator.clearPendingStreamEvent();
      return;
    }

    // Keep the event pending while another request or local mutation is active.
    // The completion path will decide whether the returned details already
    // include this event's status, avoiding an unnecessary second RPC.
    if (_refreshCoordinator.hasOperationInProgress) return;

    final current = _currentPresentation();
    if (current != null && current.order.status == pendingEvent.status) {
      _refreshCoordinator.clearPendingStreamEvent();
      return;
    }

    _refreshCoordinator.clearPendingStreamEvent();
    await _loadOrder(emit, showLoading: false);
  }

  Future<void> _loadOrder(
    Emitter<OrderDetailsState> emit, {
    required bool showLoading,
    String? successMessage,
    String? failureMessagePrefix,
  }) async {
    if (isClosed || emit.isDone) return;

    if (_refreshCoordinator.isFetchInProgress) {
      _refreshCoordinator.requestManualRefresh();
      return;
    }

    final orderId = _orderId;
    final isSellerView = _isSellerView;
    if (orderId == null || isSellerView == null) return;

    final requestContextGeneration = _contextGeneration;
    final previousPresentation = _currentPresentation();
    final requestGeneration = ++_loadGeneration;
    _refreshCoordinator.startFetch();

    if (showLoading || previousPresentation == null) {
      emit(const OrderDetailsState.loading());
    } else {
      emit(
        OrderDetailsState.loaded(
          presentation: previousPresentation,
          isUpdating: _isUpdating(),
        ),
      );
    }

    try {
      final result = await _orderRepository.getMyOrderDetails(
        orderId,
        isSellerView: isSellerView,
      );

      // تجاهل الاستجابة إذا تغير سياق الطلب أثناء انتظارها.
      if (emit.isDone ||
          requestGeneration != _loadGeneration ||
          orderId != _orderId ||
          isSellerView != _isSellerView ||
          requestContextGeneration != _contextGeneration) {
        return;
      }

      result.fold(
        (failure) {
          if (previousPresentation == null) {
            emit(OrderDetailsState.error(failure.message));
            return;
          }

          final message = failureMessagePrefix == null
              ? failure.message
              : '$failureMessagePrefix ${failure.message}';

          emit(
            OrderDetailsState.loaded(
              presentation: previousPresentation,
              message: message,
            ),
          );
        },
        (presentation) {
          emit(
            OrderDetailsState.loaded(
              presentation: presentation,
              message: successMessage,
            ),
          );
        },
      );
    } finally {
      if (requestGeneration == _loadGeneration) {
        _refreshCoordinator.finishFetch();

        if (!_refreshCoordinator.isActionInProgress && !emit.isDone) {
          _schedulePendingRefresh(emit);
        }
      }
    }
  }

  /// Drains all refresh requests received while a fetch/action was running.
  /// A stream event only requires another RPC when the loaded status does not
  /// already reflect that event. A manual refresh is also coalesced into this
  /// single follow-up request.
  void _schedulePendingRefresh(Emitter<OrderDetailsState> emit) {
    if (isClosed || emit.isDone || _refreshCoordinator.hasOperationInProgress) {
      return;
    }

    final shouldRefresh = _refreshCoordinator.consumePendingRefresh(
      orderId: _orderId,
      currentStatus: _currentPresentation()?.order.status,
    );

    if (shouldRefresh) {
      add(const OrderDetailsEvent.refreshRequested());
    }
  }

  Future<void> _performAction(
    OrderDetailsAction action,
    Emitter<OrderDetailsState> emit,
  ) async {
    final presentation = _currentPresentation();
    final orderId = _orderId;
    final isSellerView = _isSellerView;
    final actionContextGeneration = _contextGeneration;

    if (presentation == null ||
        orderId == null ||
        isSellerView == null ||
        _isUpdating() ||
        _refreshCoordinator.hasOperationInProgress) {
      return;
    }

    if (!action.isAllowedFor(presentation)) return;

    _refreshCoordinator.startAction();
    emit(
      OrderDetailsState.loaded(
        presentation: presentation,
        isUpdating: true,
      ),
    );

    try {
      final result = await action.execute(
        repository: _orderRepository,
        orderId: orderId,
      );

      if (emit.isDone ||
          orderId != _orderId ||
          isSellerView != _isSellerView ||
          actionContextGeneration != _contextGeneration) {
        return;
      }

      await result.fold<Future<void>>(
        (failure) async {
          emit(
            OrderDetailsState.loaded(
              presentation: _currentPresentation() ?? presentation,
              message: failure.message,
            ),
          );
        },
        (_) async {
          // This post-action RPC also satisfies manual/stream refresh requests
          // that arrived during the mutation. Stream events are retained until
          // this RPC completes, then compared with the returned status.
          _refreshCoordinator.clearPendingManualRefresh();
          await _loadOrder(
            emit,
            showLoading: false,
            successMessage: action.successMessage,
            failureMessagePrefix: 'تم تنفيذ الإجراء، لكن تعذر تحديث التفاصيل:',
          );
        },
      );
    } finally {
      _refreshCoordinator.finishAction();
      if (!emit.isDone) {
        _schedulePendingRefresh(emit);
      }
    }
  }

  OrderPresentation? _currentPresentation() {
    return state.maybeWhen(
      loaded: (presentation, isUpdating, message) => presentation,
      orElse: () => null,
    );
  }

  bool _isUpdating() {
    return state.maybeWhen(
      loaded: (presentation, isUpdating, message) => isUpdating,
      orElse: () => false,
    );
  }

  void _onMessageCleared(
    OrderDetailsMessageCleared event,
    Emitter<OrderDetailsState> emit,
  ) {
    state.maybeWhen(
      loaded: (presentation, isUpdating, message) {
        emit(
          OrderDetailsState.loaded(
            presentation: presentation,
            isUpdating: isUpdating,
          ),
        );
      },
      orElse: () {},
    );
  }

  @override
  Future<void> close() async {
    _loadGeneration++;
    _refreshCoordinator.clearPendingRequests();
    await _updatesSubscription.dispose();
    return super.close();
  }
}
