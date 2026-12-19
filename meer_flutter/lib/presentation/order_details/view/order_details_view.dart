import 'package:flutter/material.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/order_details/view/customer_order_details.dart';
import 'package:meer_flutter/presentation/order_details/view/seller_order_details.dart';

/// Dispatches to the customer or seller order details composition based on
/// [OrderPresentation.isSellerView].
class OrderDetailsView extends StatelessWidget {
  const OrderDetailsView({
    super.key,
    required this.presentation,
    required this.isUpdating,
    required this.onCancel,
    required this.onAccept,
    required this.onReject,
    required this.onMarkReady,
    required this.onMarkCompleted,
    required this.onOpenChat,
  });

  final OrderPresentation presentation;
  final bool isUpdating;

  final VoidCallback onCancel;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback onMarkReady;
  final VoidCallback onMarkCompleted;
  final VoidCallback onOpenChat;

  @override
  Widget build(BuildContext context) {
    if (presentation.isSellerView) {
      return SellerOrderDetailsView(
        presentation: presentation,
        isUpdating: isUpdating,
        onAccept: onAccept,
        onReject: onReject,
        onMarkReady: onMarkReady,
        onMarkCompleted: onMarkCompleted,
        onOpenChat: onOpenChat,
      );
    }

    return CustomerOrderDetailsView(
      presentation: presentation,
      isUpdating: isUpdating,
      onCancel: onCancel,
      onOpenChat: onOpenChat,
    );
  }
}
