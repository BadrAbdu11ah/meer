import 'package:flutter/material.dart';
import 'package:meer_flutter/core/theme/app_radius.dart';
import 'package:meer_flutter/core/theme/order_status_colors.dart';

class SellerOrderStatusBadge extends StatelessWidget {
  const SellerOrderStatusBadge({
    super.key,
    required this.status,
    required this.isUpdating,
  });

  final String status;
  final bool isUpdating;

  String get _label {
    return switch (status) {
      'pending' => 'طلب جديد',
      'preparing' => 'قيد التجهيز',
      'ready' => 'جاهز للتسليم',
      'delivering' => 'جارٍ التوصيل',
      'completed' => 'مكتمل',
      'cancelled' => 'ملغي',
      _ => status,
    };
  }

  @override
  Widget build(BuildContext context) {
    if (isUpdating) {
      return const SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }

    final color = OrderStatusColors.of(context).forStatus(status);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Text(
        _label,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}
