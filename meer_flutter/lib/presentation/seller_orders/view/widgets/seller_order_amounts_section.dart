import 'package:flutter/material.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/shared/widgets/currency_amount.dart';

class SellerOrderAmountsSection extends StatelessWidget {
  final OrderInfo order;

  const SellerOrderAmountsSection({
    super.key,
    required this.order,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final productsSubtotal = order.productsSubtotal ?? order.totalAmount;

    final isDelivery = order.fulfillmentMethod == 'delivery';

    Widget buildRow(String title, Widget value) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title),
          value,
        ],
      );
    }

    return Column(
      children: [
        buildRow(
          'قيمة المنتجات',
          CurrencyAmount(amount: productsSubtotal.toStringAsFixed(2)),
        ),
        if (isDelivery) ...[
          const SizedBox(height: 10),
          buildRow(
            'رسوم التوصيل',
            order.deliveryFee == 0
                ? const Text('مجاني')
                : CurrencyAmount(amount: order.deliveryFee.toStringAsFixed(2)),
          ),
        ],
        const SizedBox(height: 12),
        const Divider(),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'إجمالي الطلب',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            CurrencyAmount(
              amount: order.totalAmount.toStringAsFixed(2),
              style: theme.textTheme.titleMedium?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.bold,
              ),
              iconHeight: 18,
            ),
          ],
        ),
      ],
    );
  }
}
