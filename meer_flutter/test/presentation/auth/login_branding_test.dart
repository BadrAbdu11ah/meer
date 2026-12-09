import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meer_flutter/presentation/auth/login/view/login_view.dart';

void main() {
  testWidgets(
    'login logo displays ordinary Meer text without letter spacing',
    (tester) async {
      final phoneController = TextEditingController();
      final phoneFocusNode = FocusNode();
      addTearDown(phoneController.dispose);
      addTearDown(phoneFocusNode.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LoginView(
              isLoading: false,
              phoneController: phoneController,
              phoneFocusNode: phoneFocusNode,
            ),
          ),
        ),
      );

      final logo = tester.widget<Text>(find.text('مير'));
      expect(logo.style?.letterSpacing, isNull);
    },
  );
}
