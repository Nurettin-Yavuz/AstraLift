import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astralift/core/theme/app_theme.dart';
import 'package:astralift/features/splash/splash_screen.dart';

void main() {
  Widget buildSplashApp({required ThemeMode themeMode}) {
    return MaterialApp(
      theme: AppTheme.acikTema,
      darkTheme: AppTheme.karanlikTema,
      themeMode: themeMode,
      home: const AcilisEkrani(checkAuthOnInit: false),
    );
  }

  group('AcilisEkrani smoke tests', () {
    testWidgets('renders cleanly in light theme without Supabase', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildSplashApp(themeMode: ThemeMode.light));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1300));

      expect(tester.takeException(), isNull);
      expect(find.text('ASTRA LIFT'), findsOneWidget);
      expect(find.text('PER ASPERA AD ASTRA'), findsOneWidget);

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, AppTheme.acikArka);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('renders cleanly in dark theme without Supabase', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildSplashApp(themeMode: ThemeMode.dark));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1300));

      expect(tester.takeException(), isNull);
      expect(find.text('ASTRA LIFT'), findsOneWidget);
      expect(find.text('PER ASPERA AD ASTRA'), findsOneWidget);

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, AppTheme.koyuArka);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });
}
