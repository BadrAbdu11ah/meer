import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/shared/orders/order_updates_subscription.dart';
import 'package:meer_flutter/repository/order_repository.dart';

part 'order_details_event.dart';
part 'order_details_state.dart';
part 'order_details_bloc.freezed.dart';

enum _OrderDetailsAction {
  cancel,
  accept,
  reject,
  markReady,
  markCompleted,
}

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
      (event, emit) => _performAction(_OrderDetailsAction.cancel, emit),
    );
    on<OrderDetailsAcceptRequested>(
      (event, emit) => _performAction(_OrderDetailsAction.accept, emit),
    );
    on<OrderDetailsRejectRequested>(
      (event, emit) => _performAction(_OrderDetailsAction.reject, emit),
    );
    on<OrderDetailsMarkReadyRequested>(
      (event, emit) => _performAction(_OrderDetailsAction.markReady, emit),
    );
    on<OrderDetailsMarkCompletedRequested>(
      (event, emit) => _performAction(_OrderDetailsAction.markCompleted, emit),
    );

    on<OrderDetailsMessageCleared>(_onMessageCleared);
  }

  final OrderRepository _orderRepository;
  late final OrderUpdatesSubscription _updatesSubscription;

  int? _orderId;
  bool? _isSellerView;

  /// Invalidates responses when this BLoC is closed or its request context
  /// changes. Fetch guards prevent concurrent requests for the same details.
  int _loadGeneration = 0;
  int _contextGeneration = 0;
  bool _isFetchInProgress = false;
  bool _isActionInProgress = false;
  bool _pendingManualRefresh = false;
  OrderStreamEvent? _pendingStreamEvent;

  void _handleStreamOrderUpdate(
    Map<int, OrderStreamEvent> eventsByOrderId,
  ) {
    final orderId = _orderId;
    if (isClosed || orderId == null) return;

    final event = eventsByOrderId[orderId];
    if (event == null) return;

    _rememberStreamEvent(event);
    add(const OrderDetailsEvent.streamRefreshRequested());
  }

  void _rememberStreamEvent(OrderStreamEvent event) {
    final pending = _pendingStreamEvent;
    if (pending == null ||
        !event.updatedAt.toUtc().isBefore(pending.updatedAt.toUtc())) {
      _pendingStreamEvent = event;
    }
  }

  Future<void> _onLoadRequested(
    OrderDetailsLoadRequested event,
    Emitter<OrderDetailsState> emit,
  ) async {
    final contextChanged =
        _orderId != event.orderId || _isSellerView != event.isSellerView;

    if (contextChanged) {
      _contextGeneration++;
      _pendingStreamEvent = null;
    }
    _orderId = event.orderId;
    _isSellerView = event.isSellerView;
    _updatesSubscription.start();

    if (_isFetchInProgress || _isActionInProgress) {
      _pendingManualRefresh = true;
      return;
    }

    await _loadOrder(emit, showLoading: true);
  }

  Future<void> _onRefreshRequested(
    OrderDetailsRefreshRequested event,
    Emitter<OrderDetailsState> emit,
  ) async {
    if (_isFetchInProgress || _isActionInProgress) {
      _pendingManualRefresh = true;
      return;
    }

    await _loadOrder(emit, showLoading: false);
  }

  Future<void> _onStreamRefreshRequested(
    OrderDetailsStreamRefreshRequested event,
    Emitter<OrderDetailsState> emit,
  ) async {
    final pendingEvent = _pendingStreamEvent;
    if (pendingEvent == null) return;
    if (pendingEvent.orderId != _orderId) {
      _pendingStreamEvent = null;
      return;
    }

    // Keep the event pending while another request or local mutation is active.
    // The completion path will decide whether the returned details already
    // include this event's status, avoiding an unnecessary second RPC.
    if (_isFetchInProgress || _isActionInProgress) return;

    final current = _currentPresentation();
    if (current != null && current.order.status == pendingEvent.status) {
      _pendingStreamEvent = null;
      return;
    }

    _pendingStreamEvent = null;
    await _loadOrder(emit, showLoading: false);
  }

  Future<void> _loadOrder(
    Emitter<OrderDetailsState> emit, {
    required bool showLoading,
    String? successMessage,
    String? failureMessagePrefix,
  }) async {
    if (isClosed || emit.isDone) return;

    if (_isFetchInProgress) {
      _pendingManualRefresh = true;
      return;
    }

    final orderId = _orderId;
    final isSellerView = _isSellerView;
    if (orderId == null || isSellerView == null) return;

    final requestContextGeneration = _contextGeneration;
    final previousPresentation = _currentPresentation();
    final requestGeneration = ++_loadGeneration;
    _isFetchInProgress = true;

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
        _isFetchInProgress = false;
        if (!_isActionInProgress && !emit.isDone) {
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
    if (isClosed || emit.isDone || _isFetchInProgress || _isActionInProgress) {
      return;
    }

    final pendingEvent = _pendingStreamEvent;
    final current = _currentPresentation();
    final streamRefreshNeeded =
        pendingEvent != null &&
        pendingEvent.orderId == _orderId &&
        (current == null || current.order.status != pendingEvent.status);
    final shouldRefresh = streamRefreshNeeded || _pendingManualRefresh;

    _pendingStreamEvent = null;
    _pendingManualRefresh = false;

    if (shouldRefresh) {
      add(const OrderDetailsEvent.refreshRequested());
    }
  }

  Future<void> _performAction(
    _OrderDetailsAction action,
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
        _isFetchInProgress ||
        _isActionInProgress) {
      return;
    }

    if (!_isActionAllowed(presentation, action)) return;

    _isActionInProgress = true;
    emit(
      OrderDetailsState.loaded(
        presentation: presentation,
        isUpdating: true,
      ),
    );

    try {
      final result = switch (action) {
        _OrderDetailsAction.cancel => await _orderRepository.cancelMyOrder(
          orderId,
        ),
        _OrderDetailsAction.accept => await _orderRepository.acceptMyOrder(
          orderId,
        ),
        _OrderDetailsAction.reject => await _orderRepository.rejectMyOrder(
          orderId,
        ),
        _OrderDetailsAction.markReady =>
          await _orderRepository.markMyOrderReady(
            orderId,
          ),
        _OrderDetailsAction.markCompleted =>
          await _orderRepository.markMyOrderCompleted(orderId),
      };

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
          _pendingManualRefresh = false;
          await _loadOrder(
            emit,
            showLoading: false,
            successMessage: _successMessage(action),
            failureMessagePrefix: 'تم تنفيذ الإجراء، لكن تعذر تحديث التفاصيل:',
          );
        },
      );
    } finally {
      _isActionInProgress = false;
      if (!emit.isDone) {
        _schedulePendingRefresh(emit);
      }
    }
  }

  bool _isActionAllowed(
    OrderPresentation presentation,
    _OrderDetailsAction action,
  ) {
    final status = presentation.order.status;

    if (!presentation.isSellerView) {
      return action == _OrderDetailsAction.cancel && status == 'pending';
    }

    return switch (action) {
      _OrderDetailsAction.accept ||
      _OrderDetailsAction.reject => status == 'pending',
      _OrderDetailsAction.markReady => status == 'preparing',
      _OrderDetailsAction.markCompleted => status == 'ready',
      _OrderDetailsAction.cancel => false,
    };
  }

  String _successMessage(_OrderDetailsAction action) {
    return switch (action) {
      _OrderDetailsAction.cancel => 'تم إلغاء الطلب بنجاح.',
      _OrderDetailsAction.accept => 'تم قبول الطلب.',
      _OrderDetailsAction.reject => 'تم رفض الطلب.',
      _OrderDetailsAction.markReady => 'تم تأكيد جاهزية الطلب.',
      _OrderDetailsAction.markCompleted => 'تم تأكيد تسليم الطلب للمشتري.',
    };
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
    _pendingStreamEvent = null;
    _pendingManualRefresh = false;
    await _updatesSubscription.dispose();
    return super.close();
  }
}
