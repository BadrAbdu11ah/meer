import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/order_details/logic/order_details_action.dart';
import 'package:meer_flutter/presentation/order_details/logic/order_details_refresh_coordinator.dart';
import 'package:meer_flutter/presentation/shared/orders/order_updates_subscription.dart';
import 'package:meer_flutter/repository/order_repository.dart';

part 'order_details_event.dart';
part 'order_details_state.dart';
part 'order_details_handlers.dart';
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

    on<OrderDetailsLoadRequested>(
      (event, emit) => _onLoadRequested(event, emit),
    );
    on<OrderDetailsRefreshRequested>(
      (event, emit) => _onRefreshRequested(event, emit),
    );
    on<OrderDetailsStreamRefreshRequested>(
      (event, emit) => _onStreamRefreshRequested(event, emit),
    );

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

    on<OrderDetailsMessageCleared>(
      (event, emit) => _onMessageCleared(event, emit),
    );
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

  @override
  Future<void> close() async {
    _loadGeneration++;
    _refreshCoordinator.clearPendingRequests();
    await _updatesSubscription.dispose();
    return super.close();
  }
}
