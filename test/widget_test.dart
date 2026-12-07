// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/main.dart';

void main() {
  testWidgets('shows the welcome image and social links', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    final welcomeImage = tester.widget<Image>(find.byType(Image));
    expect(
      (welcomeImage.image as AssetImage).assetName,
      'assets/images/social_welcome.png',
    );
    expect(find.text('واتساب'), findsOneWidget);
    expect(find.text('إنستغرام'), findsOneWidget);
    expect(find.text('الدخول إلى التطبيق'), findsOneWidget);
  });
}
