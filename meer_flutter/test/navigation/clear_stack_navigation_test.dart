import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meer_flutter/core/routes/app_navigator.dart';

void main() {
  testWidgets(
    'clearStackAndNavigate waits for the navigator and clears the stack',
    (tester) async {
      // لا يوجد Navigator بعد: يجب ألا يفشل الاستدعاء.
      clearStackAndNavigate('/loginScreen');

      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: appNavigatorKey,
          initialRoute: '/start',
          onGenerateRoute: (settings) {
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => Scaffold(
                body: Text('route:${settings.name}'),
              ),
            );
          },
        ),
      );

      // إعادة المحاولة بعد الإطار تنتظر جاهزية الـ Navigator،
      // ثم يكتمل انتقال المسار وحذفه للمسار السابق.
      await tester.pumpAndSettle();

      expect(find.text('route:/loginScreen'), findsOneWidget);
      expect(find.text('route:/start'), findsNothing);
    },
  );
}
