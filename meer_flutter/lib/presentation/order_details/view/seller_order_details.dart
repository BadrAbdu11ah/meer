import 'package:flutter/material.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/customer_orders/view/widgets/order_item_tile.dart';
import 'package:meer_flutter/presentation/seller_orders/view/widgets/seller_order_actions.dart';
import 'package:meer_flutter/presentation/seller_orders/view/widgets/seller_order_amounts_section.dart';
import 'package:meer_flutter/presentation/seller_orders/view/widgets/seller_order_fulfillment_section.dart';
import 'package:meer_flutter/presentation/shared/widgets/order/order_section_card.dart';
import 'package:meer_flutter/presentation/shared/widgets/order/order_status_chip.dart';

/// Seller-facing order details: an operational layout focused on identifying
/// the order, preparing it, and executing the next action.
class SellerOrderDetailsView extends StatelessWidget {
  const SellerOrderDetailsView({
    super.key,
    required this.presentation,
    required this.isUpdating,
    required this.onAccept,
    required this.onReject,
    required this.onMarkReady,
    required this.onMarkCompleted,
    required this.onOpenChat,
  });

  final OrderPresentation presentation;
  final bool isUpdating;

  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback onMarkReady;
  final VoidCallback onMarkCompleted;
  final VoidCallback onOpenChat;

  String _formatDate(DateTime date) {
    final localDate = date.toLocal();

    final day = localDate.day.toString().padLeft(2, '0');
    final month = localDate.month.toString().padLeft(2, '0');
    final hour = localDate.hour.toString().padLeft(2, '0');
    final minute = localDate.minute.toString().padLeft(2, '0');

    return '$day/$month/${localDate.year} - $hour:$minute';
  }

  /// Operational hint describing what the seller should do next.
  String _nextStepHint(OrderInfo order) {
    final isPickup = order.fulfillmentMethod == 'pickup';

    return switch (order.status) {
      'pending' => 'بانتظار قرارك: قبول الطلب أو رفضه',
      'preparing' => 'جهّز المنتجات ثم علّم الطلب كجاهز',
      'ready' =>
        isPickup
            ? 'الطلب جاهز — سلّمه للعميل عند استلامه'
            : 'الطلب جاهز — أكّد تسليمه للعميل',
      'delivering' => 'الطلب في مرحلة التوصيل',
      'completed' => 'اكتمل الطلب — لا توجد إجراءات مطلوبة',
      'cancelled' => 'تم إلغاء الطلب — لا توجد إجراءات مطلوبة',
      _ => 'حالة الطلب: ${order.status}',
    };
  }

  bool get _hasActions {
    return switch (presentation.order.status) {
      'pending' || 'preparing' || 'ready' => true,
      _ => false,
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

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 1. تعريف الطلب والحالة التشغيلية.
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
                      isSellerView: true,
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
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.flag_outlined,
                      size: 18,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _nextStepHint(order),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // 2. معلومات العميل.
        OrderSectionCard(
          title: 'العميل',
          icon: Icons.person_outline,
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: colors.primary.withValues(alpha: 0.12),
                child: Icon(
                  Icons.person_outline,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 12),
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

        // 3. المنتجات التي يجب تجهيزها.
        OrderSectionCard(
          title: 'المنتجات المطلوبة (${items.length})',
          icon: Icons.restaurant_menu_outlined,
          child: _buildItemsList(items),
        ),

        const SizedBox(height: 12),

        // 4. طريقة التنفيذ وعنوان التسليم.
        OrderSectionCard(
          title: order.fulfillmentMethod == 'pickup'
              ? 'استلام من الأسرة'
              : 'توصيل إلى العميل',
          icon: order.fulfillmentMethod == 'pickup'
              ? Icons.store_outlined
              : Icons.delivery_dining_outlined,
          child: SellerOrderFulfillmentSection(order: order),
        ),

        const SizedBox(height: 12),

        // 5. الملخص المالي.
        OrderSectionCard(
          title: 'ملخص المبلغ',
          icon: Icons.payments_outlined,
          child: SellerOrderAmountsSection(order: order),
        ),

        const SizedBox(height: 12),

        // 6. الإجراء التشغيلي التالي.
        if (_hasActions)
          OrderSectionCard(
            title: 'الإجراء التالي',
            icon: Icons.bolt_outlined,
            child: SellerOrderActions(
              status: order.status,
              isUpdating: isUpdating,
              onAccept: onAccept,
              onReject: onReject,
              onMarkReady: onMarkReady,
              onMarkCompleted: onMarkCompleted,
            ),
          )
        else
          OrderSectionCard(
            title: 'الإجراء التالي',
            icon: Icons.check_circle_outline,
            child: Text(
              _nextStepHint(order),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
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

        const SizedBox(height: 24),
      ],
    );
  }
}
