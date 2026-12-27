import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/account/view/account_view.dart';
import 'package:meer_flutter/presentation/account/view/widgets/account_user_info.dart';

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

  testWidgets('edit account button lives inside the user info card', (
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

    // الزر داخل بطاقة معلومات المستخدم نفسها.
    final button = find.widgetWithText(TextButton, 'تعديل معلومات الحساب');
    expect(button, findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AccountUserInfo),
        matching: button,
      ),
      findsOneWidget,
    );

    // العنصر القديم أُزيل من قسم «الحساب»: لا عنوان فرعي له بعد الآن.
    expect(find.text('الاسم وعنوان التوصيل وطرق تسجيل الدخول'), findsNothing);

    // تسجيل الخروج ما زال موجودًا في مكانه.
    expect(find.text('تسجيل الخروج'), findsOneWidget);
  });

  testWidgets('tapping the card edit button calls onEditAccount', (
    tester,
  ) async {
    var editCalls = 0;
    var signOutCalls = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AccountView(
            isSeller: false,
            profile: _profile,
            onManageProducts: _noop,
            onManageOrders: _noop,
            onEditStore: _noop,
            onSignOut: () => signOutCalls++,
            onEnableNotifications: _noop,
            onSendTestNotification: null,
            onStartSelling: _noop,
            onEditAccount: () => editCalls++,
          ),
        ),
      ),
    );

    await tester.tap(
      find.widgetWithText(TextButton, 'تعديل معلومات الحساب'),
    );
    await tester.pump();

    expect(editCalls, 1);
    expect(signOutCalls, 0);

    await tester.tap(find.text('تسجيل الخروج'));
    await tester.pump();

    expect(signOutCalls, 1);
    expect(editCalls, 1);
  });
}

final _profile = MeerUserProfile(
  fullName: 'مستخدم تجريبي',
  phone: '966500000001',
  role: 'customer',
  createdAt: DateTime.utc(2026),
);

void _noop() {}
