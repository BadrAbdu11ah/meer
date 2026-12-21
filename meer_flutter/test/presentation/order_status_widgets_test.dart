import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meer_flutter/core/theme/app_theme.dart';
import 'package:meer_flutter/core/theme/order_status_colors.dart';
import 'package:meer_flutter/presentation/seller_orders/view/widgets/seller_order_status_badge.dart';
import 'package:meer_flutter/presentation/shared/widgets/order/order_status_chip.dart';

void main() {
  const statuses = [
    'pending',
    'preparing',
    'ready',
    'delivering',
    'completed',
    'cancelled',
  ];

  Color badgeTextColor(WidgetTester tester) {
    final text = tester.widget<Text>(find.byType(Text).first);
    return text.style!.color!;
  }

  for (final brightness in Brightness.values) {
    final theme = AppTheme.build(brightness);
    final statusColors = theme.extension<OrderStatusColors>()!;

    group('OrderStatusChip ($brightness)', () {
      for (final status in statuses) {
        testWidgets('renders "$status" with its semantic color', (
          tester,
        ) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Scaffold(
                body: OrderStatusChip(status: status),
              ),
            ),
          );

          expect(badgeTextColor(tester), statusColors.forStatus(status));
        });
      }

      testWidgets('falls back to neutral for unknown statuses', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: const Scaffold(body: OrderStatusChip(status: 'unknown_x')),
          ),
        );

        expect(badgeTextColor(tester), statusColors.unknown);
      });
    });

    group('SellerOrderStatusBadge ($brightness)', () {
      for (final status in statuses) {
        testWidgets('renders "$status" with its semantic color', (
          tester,
        ) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Scaffold(
                body: SellerOrderStatusBadge(
                  status: status,
                  isUpdating: false,
                ),
              ),
            ),
          );

          expect(badgeTextColor(tester), statusColors.forStatus(status));
        });
      }

      testWidgets('falls back to neutral for unknown statuses', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: const Scaffold(
              body: SellerOrderStatusBadge(
                status: 'unknown_x',
                isUpdating: false,
              ),
            ),
          ),
        );

        expect(badgeTextColor(tester), statusColors.unknown);
      });

      testWidgets('shows a progress indicator while updating', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: const Scaffold(
              body: SellerOrderStatusBadge(
                status: 'pending',
                isUpdating: true,
              ),
            ),
          ),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.byType(Text), findsNothing);
      });
    });
  }
}
