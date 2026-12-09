import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meer_flutter/presentation/auth/login/view/login_view.dart';

void main() {
  testWidgets(
    'login branding displays the Meer logo',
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

      final logoFinder = find.byWidgetPredicate(
        (widget) {
          if (widget is! Image) return false;
          final image = widget.image;
          return image is AssetImage &&
              image.assetName == 'assets/images/meer_logo.png';
        },
      );
      expect(logoFinder, findsOneWidget);
      expect(tester.widget<Image>(logoFinder).semanticLabel, 'شعار مير');
    },
  );
}
