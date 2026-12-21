import 'package:flutter/material.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/theme/app_radius.dart';
import 'package:meer_flutter/presentation/shared/widgets/currency_amount.dart';
import 'package:meer_flutter/presentation/shared/widgets/order/order_status_chip.dart';

class CustomerOrderCard extends StatelessWidget {
  const CustomerOrderCard({
    super.key,
    required this.presentation,
    this.isHighlighted = false,
    required this.onTap,
  });

  final OrderPresentation presentation;
  final bool isHighlighted;
  final VoidCallback onTap;

  OrderInfo get order => presentation.order;

  String _statusDescription(String status) {
    final isPickup = order.fulfillmentMethod == 'pickup';

    return switch (status) {
      'pending' => 'بانتظار قبول الأسرة للطلب',
      'preparing' => 'الأسرة تحضّر طلبك الآن',
      'ready' =>
        isPickup
            ? 'طلبك جاهز — يمكنك استلامه من الأسرة'
            : 'طلبك جاهز — في انتظار التوصيل',
      'delivering' => 'طلبك في الطريق إليك',
      'completed' => 'تم تسليم طلبك بنجاح',
      'cancelled' => 'تم إلغاء هذا الطلب',
      _ => 'حالة الطلب: $status',
    };
  }

  /// Progress of the customer-facing journey, 0..1. Cancelled orders show no
  /// progress.
  double get _progress {
    return switch (order.status) {
      'pending' => 0.15,
      'preparing' => 0.45,
      'ready' || 'delivering' => 0.75,
      'completed' => 1,
      _ => 0,
    };
  }

  String _formatDate(DateTime date) {
    final localDate = date.toLocal();
    final day = localDate.day.toString().padLeft(2, '0');
    final month = localDate.month.toString().padLeft(2, '0');
    final hour = localDate.hour.toString().padLeft(2, '0');
    final minute = localDate.minute.toString().padLeft(2, '0');

    return '$day/$month/${localDate.year} - $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final itemCount = order.items?.length ?? 0;
    final isCancelled = order.status == 'cancelled';
    final isPickup = order.fulfillmentMethod == 'pickup';

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(
          color: isHighlighted ? colors.primary : colors.outlineVariant,
          width: isHighlighted ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'طلب رقم #${order.id ?? '-'}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatDate(order.createdAt),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  OrderStatusChip(
                    status: order.status,
                    fulfillmentMethod: order.fulfillmentMethod,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    isCancelled ? Icons.info_outline : Icons.timelapse_outlined,
                    size: 18,
                    color: isCancelled ? colors.error : colors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _statusDescription(order.status),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isCancelled ? colors.error : null,
                      ),
                    ),
                  ),
                ],
              ),
              if (!isCancelled) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: _progress,
                    minHeight: 5,
                    backgroundColor: colors.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(
                    Icons.storefront_outlined,
                    size: 19,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      presentation.counterpartyName,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    'الأسرة',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Divider(height: 1, color: colors.outlineVariant),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.shopping_bag_outlined,
                    size: 17,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$itemCount منتجات',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(width: 16),
                  Icon(
                    isPickup
                        ? Icons.store_outlined
                        : Icons.delivery_dining_outlined,
                    size: 17,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isPickup ? 'استلام' : 'توصيل',
                    style: theme.textTheme.bodySmall,
                  ),
                  const Spacer(),
                  CurrencyAmount(
                    amount: order.totalAmount.toStringAsFixed(2),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                    iconHeight: 18,
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 14,
                    color: colors.onSurfaceVariant,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
