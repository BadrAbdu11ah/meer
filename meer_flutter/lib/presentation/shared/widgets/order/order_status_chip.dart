import 'package:flutter/material.dart';

/// Role-aware order status pill shared by the customer and seller order UIs.
///
/// [isSellerView] switches the labels to the operational wording used by the
/// seller, while [fulfillmentMethod] refines the customer-facing "ready"
/// label between pickup and delivery.
class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({
    super.key,
    required this.status,
    this.fulfillmentMethod,
    this.isSellerView = false,
  });

  final String status;
  final String? fulfillmentMethod;
  final bool isSellerView;

  String get _label {
    final isPickup = fulfillmentMethod == 'pickup';

    return switch (status) {
      'pending' => isSellerView ? 'طلب جديد' : 'بانتظار قبول الأسرة',
      'preparing' => 'قيد التجهيز',
      'ready' =>
        isSellerView
            ? 'جاهز للتسليم'
            : isPickup
            ? 'جاهز للاستلام'
            : 'جاهز للتوصيل',
      'delivering' => 'جارٍ التوصيل',
      'completed' => 'مكتمل',
      'cancelled' => 'ملغي',
      _ => 'حالة الطلب: $status',
    };
  }

  Color _color(ColorScheme colors) {
    return switch (status) {
      'pending' => colors.tertiary,
      'preparing' => colors.primary,
      'ready' => colors.secondary,
      'delivering' => colors.primary,
      'completed' => Colors.green,
      'cancelled' => colors.error,
      _ => colors.onSurfaceVariant,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = _color(colors);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}
