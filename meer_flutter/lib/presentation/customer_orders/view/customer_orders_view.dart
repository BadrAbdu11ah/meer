import 'package:flutter/material.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/constant/app_route.dart';
import 'package:meer_flutter/core/routes/order_details_route_arguments.dart';
import 'package:meer_flutter/presentation/customer_orders/view/widgets/customer_order_card.dart';
import 'package:meer_flutter/presentation/customer_orders/view/widgets/customer_order_empty.dart';

class CustomerOrdersView extends StatelessWidget {
  const CustomerOrdersView({
    super.key,
    required this.orders,
    this.targetOrderId,
    this.onRefreshRequested,
    this.onExploreProducts,
  });

  final List<OrderPresentation> orders;
  final int? targetOrderId;
  final Future<void> Function()? onRefreshRequested;
  final VoidCallback? onExploreProducts;

  @override
  Widget build(BuildContext context) {
    final Widget content;

    if (orders.isEmpty) {
      content = LayoutBuilder(
        builder: (context, constraints) {
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(24),
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 48).clamp(
                    0.0,
                    double.infinity,
                  ),
                ),
                child: CustomerOrderEmpty(
                  onExploreProducts: onExploreProducts,
                ),
              ),
            ],
          );
        },
      );
    } else {
      final targetIndex = targetOrderId == null
          ? -1
          : orders.indexWhere(
              (presentation) => presentation.order.id == targetOrderId,
            );

      final displayOrders = targetIndex > 0
          ? [
              orders[targetIndex],
              ...orders.take(targetIndex),
              ...orders.skip(targetIndex + 1),
            ]
          : orders;

      content = ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: displayOrders.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final presentation = displayOrders[index];
          final orderId = presentation.order.id;

          return CustomerOrderCard(
            key: ValueKey('customer-order-$orderId'),
            presentation: presentation,
            isHighlighted: targetOrderId != null && orderId == targetOrderId,
            onTap: () {
              if (orderId == null) return;

              Navigator.of(context).pushNamed(
                AppRoute.orderDetailsScreen,
                arguments: OrderDetailsRouteArguments(
                  orderId: orderId,
                  isSellerView: false,
                ),
              );
            },
          );
        },
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        await onRefreshRequested?.call();
      },
      child: content,
    );
  }
}
