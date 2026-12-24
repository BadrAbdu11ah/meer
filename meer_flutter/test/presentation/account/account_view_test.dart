import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/account/view/account_view.dart';

void main() {
  testWidgets('shows test notification action when callback is provided', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AccountView(
            isSeller: false,
            profile: _profile,
            onManageProducts: _noop,
            onManageOrders: _noop,
            onEditStore: _noop,
            onSignOut: _noop,
            onEnableNotifications: _noop,
            onSendTestNotification: _noop,
            onStartSelling: _noop,
            onEditAccount: _noop,
          ),
        ),
      ),
    );

    expect(find.text('اختبار الإشعارات'), findsOneWidget);
    expect(find.text('تفعيل الإشعارات'), findsOneWidget);
    expect(find.text('تعديل معلومات الحساب'), findsOneWidget);
  });

  testWidgets(
    'hides test action but keeps activation action without callback',
    (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AccountView(
              isSeller: false,
              profile: _profile,
              onManageProducts: _noop,
              onManageOrders: _noop,
              onEditStore: _noop,
              onSignOut: _noop,
              onEnableNotifications: _noop,
              onSendTestNotification: null,
              onStartSelling: _noop,
              onEditAccount: _noop,
            ),
          ),
        ),
      );

      expect(find.text('اختبار الإشعارات'), findsNothing);
      expect(find.text('تفعيل الإشعارات'), findsOneWidget);
    },
  );
}

final _profile = MeerUserProfile(
  fullName: 'مستخدم تجريبي',
  phone: '966500000001',
  role: 'customer',
  createdAt: DateTime.utc(2026),
);

void _noop() {}
