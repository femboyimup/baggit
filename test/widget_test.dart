import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:baggit/main.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    AuthManager.instance.resetForTesting();
    LuggageManager.instance.resetForTesting();
    FirebaseGpsService.instance.resetForTesting();
    await ThemeManager.instance.init();
    await AuthManager.instance.init();
  });

  testWidgets('Menampilkan LoginScreen M3 Expressive tema terang & gelap',
      (WidgetTester tester) async {
    await tester.pumpWidget(const BaggitApp());
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Baggit.'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Lanjutkan Mode Offline'), findsOneWidget);

    await ThemeManager.instance.toggleTheme(true);
    await tester.pumpAndSettle();
    expect(ThemeManager.instance.isDarkMode, isTrue);
  });

  testWidgets('MainNavigationScaffold memakai M3 NavigationBar',
      (WidgetTester tester) async {
    await AuthManager.instance.continueOfflineGuest();
    await LuggageManager.instance.init();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildBaggitExpressiveTheme(brightness: Brightness.light),
        home: const MainNavigationScaffold(),
      ),
    );
    await tester.pump();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Koper'), findsOneWidget);
    expect(find.text('Setelan'), findsOneWidget);

    await tester.tap(find.text('Setelan'));
    await tester.pumpAndSettle();
    expect(find.text('Mode Gelap'), findsOneWidget);
  });

  testWidgets('PeringatanKritisScreen menampilkan tombol darurat tegas',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildBaggitExpressiveTheme(brightness: Brightness.light),
        home: const PeringatanKritisScreen(
          luggageName: 'Koper Kabin',
          radius: 15,
          isAnchorMode: true,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('PERHATIAN!'), findsOneWidget);
    expect(find.text('Matikan Alarm & Cari Koper'), findsOneWidget);
    expect(find.text('Matikan Alarm & Kembali'), findsOneWidget);
  });
}
