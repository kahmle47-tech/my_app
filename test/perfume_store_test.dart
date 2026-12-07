import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:my_app/local_store_settings.dart';
import 'package:my_app/perfume_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('the store starts in offline demo mode', (tester) async {
    await tester.pumpWidget(const PerfumeStoreApp());
    await tester.pumpAndSettle();

    expect(
      find.text('وضع تجريبي: بيانات المتجر غير متصلة بالخادم.'),
      findsOneWidget,
    );
  });

  testWidgets('sign-in offers Google and Facebook authentication', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SignInScreen()));

    expect(find.text('هلا وسهلا بيكم'), findsOneWidget);
    expect(find.text('المتابعة باستخدام Google'), findsOneWidget);
    expect(find.text('المتابعة باستخدام Facebook'), findsOneWidget);
  });

  test('local store settings persist on this device', () async {
    final LocalStoreSettings settings = LocalStoreSettings.instance;
    await settings.save(
      storeName: 'متجر تجريبي',
      whatsAppNumber: '+964 770 123 4567',
    );
    await settings.load();

    expect(settings.storeName, 'متجر تجريبي');
    expect(settings.whatsAppNumber, '9647701234567');
  });

  test('legacy store name migrates to the new brand', () async {
    SharedPreferences.setMockInitialValues({
      'local_store_settings': ['عطور حسين رائد', '9647830120286'],
    });

    final LocalStoreSettings settings = LocalStoreSettings.instance;
    await settings.load();

    expect(settings.storeName, 'حسين رعد براند');
    expect(
      (await SharedPreferences.getInstance())
          .getStringList('local_store_settings')?.first,
      'حسين رعد براند',
    );
  });

  testWidgets('the local assistant answers perfume price questions', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ChatPage())),
    );

    await tester.enterText(find.byType(TextField), 'ما سعر العطور؟');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('مساعد تجريبي يعمل محليًا'), findsOneWidget);
    expect(find.textContaining('تجد أسعار العطور'), findsOneWidget);
  });

  testWidgets('the main menu opens developer contact settings', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: StoreShell(firebaseReady: false)),
    );

    await tester.tap(find.byTooltip('القائمة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الإعدادات والمطور'));
    await tester.pumpAndSettle();

    expect(find.text('المطور أحمد علي'), findsOneWidget);
    expect(find.text('07821291268'), findsOneWidget);
    expect(find.text('حساب إنستغرام: dcci0'), findsOneWidget);
  });

  testWidgets('account sign-in is available with Firestore disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AccountPage(
          user: null,
          firebaseReady: false,
          firebaseError: null,
        ),
      ),
    );

    expect(find.text('تسجيل الدخول أو إنشاء حساب'), findsOneWidget);
    expect(
      find.text('تعمل المصادقة بالحساب دون حفظ ملفك في قاعدة البيانات حاليًا.'),
      findsOneWidget,
    );
  });

  testWidgets('protected settings hide controls until admin authentication', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ProtectedSettingsScreen()));

    expect(find.text('فتح الإعدادات'), findsOneWidget);
    expect(
      find.text('نسيت كلمة المرور؟ أرسل رابط الاستعادة بالبريد'),
      findsOneWidget,
    );
    expect(find.text('أول مرة؟ إنشاء كلمة مرور المدير'), findsOneWidget);
    expect(find.text('اسم المتجر'), findsNothing);
    expect(find.text('حفظ الإعدادات'), findsNothing);

    await tester.tap(find.text('أول مرة؟ إنشاء كلمة مرور المدير'));
    await tester.pump();

    expect(find.text('تأكيد كلمة المرور'), findsOneWidget);
    expect(find.text('إنشاء كلمة المرور لأول مرة'), findsOneWidget);
    expect(find.text('حفظ الإعدادات'), findsNothing);
  });
}
