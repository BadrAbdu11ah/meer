import 'package:flutter/material.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/customer_orders/view/widgets/customer_order_amounts_section.dart';
import 'package:meer_flutter/presentation/customer_orders/view/widgets/customer_order_fulfillment_section.dart';
import 'package:meer_flutter/presentation/customer_orders/view/widgets/order_item_tile.dart';
import 'package:meer_flutter/presentation/customer_orders/view/widgets/order_status_tracker.dart';
import 'package:meer_flutter/presentation/shared/widgets/order/order_section_card.dart';
import 'package:meer_flutter/presentation/shared/widgets/order/order_status_chip.dart';

/// Customer-facing order details: tracking-first layout focused on what
/// happened, what is happening, and what happens next.
class CustomerOrderDetailsView extends StatelessWidget {
  const CustomerOrderDetailsView({
    super.key,
    required this.presentation,
    required this.isUpdating,
    required this.onCancel,
    required this.onOpenChat,
  });

  final OrderPresentation presentation;
  final bool isUpdating;

  final VoidCallback onCancel;
  final VoidCallback onOpenChat;

  String _formatDate(DateTime date) {
    final localDate = date.toLocal();

    final day = localDate.day.toString().padLeft(2, '0');
    final month = localDate.month.toString().padLeft(2, '0');
    final hour = localDate.hour.toString().padLeft(2, '0');
    final minute = localDate.minute.toString().padLeft(2, '0');

    return '$day/$month/${localDate.year} - $hour:$minute';
  }

  String _statusDescription(OrderInfo order) {
    final isPickup = order.fulfillmentMethod == 'pickup';

    return switch (order.status) {
      'pending' => 'بانتظار قبول الأسرة للطلب',
      'preparing' => 'الأسرة تحضّر طلبك الآن',
      'ready' =>
        isPickup
            ? 'طلبك جاهز — يمكنك استلامه من الأسرة'
            : 'طلبك جاهز — في انتظار التوصيل',
      'delivering' => 'طلبك في الطريق إليك',
      'completed' => 'تم تسليم طلبك بنجاح',
      'cancelled' => 'تم إلغاء هذا الطلب',
      _ => 'حالة الطلب: ${order.status}',
    };
  }

  Widget _buildItemsList(List<OrderItem> items) {
    if (items.isEmpty) {
      return const Text('لا توجد تفاصيل للمنتجات.');
    }

    return Column(
      children: [
        for (var index = 0; index < items.length; index++) ...[
          if (index > 0) const Divider(),
          OrderItemTile(item: items[index]),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final order = presentation.order;
    final items = order.items ?? const <OrderItem>[];
    final isCancelled = order.status == 'cancelled';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 1. ملخص الطلب والحالة الحالية.
        Card(
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'طلب رقم #${order.id ?? '-'}',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    OrderStatusChip(
                      status: order.status,
                      fulfillmentMethod: order.fulfillmentMethod,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _formatDate(order.createdAt),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _statusDescription(order),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isCancelled ? colors.error : colors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // 2. مسار تتبع الطلب — العنصر الأبرز في شاشة العميل.
        OrderSectionCard(
          title: 'تقدم طلبك',
          icon: Icons.timelapse_outlined,
          child: OrderStatusTracker(
            status: order.status,
            fulfillmentMethod: order.fulfillmentMethod,
          ),
        ),

        const SizedBox(height: 12),

        // 3. معلومات الأسرة.
        OrderSectionCard(
          title: 'الأسرة',
          icon: Icons.storefront_outlined,
          child: Row(
            children: [
              Icon(
                Icons.storefront_outlined,
                color: colors.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  presentation.counterpartyName,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // 4. المنتجات والكميات.
        OrderSectionCard(
          title: 'المنتجات (${items.length})',
          icon: Icons.shopping_bag_outlined,
          child: _buildItemsList(items),
        ),

        const SizedBox(height: 12),

        // 5. طريقة التنفيذ والعنوان.
        OrderSectionCard(
          title: order.fulfillmentMethod == 'pickup'
              ? 'الاستلام من الأسرة'
              : 'التوصيل',
          icon: order.fulfillmentMethod == 'pickup'
              ? Icons.store_outlined
              : Icons.delivery_dining_outlined,
          child: CustomerOrderFulfillmentSection(order: order),
        ),

        const SizedBox(height: 12),

        // 6. الملخص المالي.
        OrderSectionCard(
          title: 'ملخص المبلغ',
          icon: Icons.payments_outlined,
          child: CustomerOrderAmountsSection(order: order),
        ),

        const SizedBox(height: 12),

        // 7. محادثة الطلب.
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            key: const ValueKey('order-details-chat'),
            onPressed: onOpenChat,
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text('فتح محادثة الطلب'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),

        // 8. إلغاء الطلب عند السماح بذلك.
        if (order.status == 'pending') ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: isUpdating ? null : onCancel,
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.error,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: isUpdating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.cancel_outlined),
              label: Text(
                isUpdating ? 'جارٍ إلغاء الطلب...' : 'إلغاء الطلب',
              ),
            ),
          ),
        ],

        const SizedBox(height: 24),
      ],
    );
  }
}
