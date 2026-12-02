import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astralift/core/theme/app_theme.dart';
import 'package:astralift/core/theme/app_tokens.dart';
import 'package:astralift/core/widgets/app_widgets.dart';

void main() {
  Widget wrapWithApp(Widget child, {ThemeMode themeMode = ThemeMode.dark}) {
    return MaterialApp(
      theme: AppTheme.acikTema,
      darkTheme: AppTheme.karanlikTema,
      themeMode: themeMode,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    );
  }

  group('AppCard', () {
    testWidgets('renders child and triggers onTap callback', (
      WidgetTester tester,
    ) async {
      var tapCount = 0;

      await tester.pumpWidget(
        wrapWithApp(
          AppCard(
            onTap: () => tapCount++,
            child: const Text('Antrenman Karti'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Antrenman Karti'), findsOneWidget);
      expect(find.byType(InkWell), findsOneWidget);

      await tester.tap(find.text('Antrenman Karti'));
      await tester.pumpAndSettle();

      expect(tapCount, 1);
    });

    testWidgets('renders static card without InkWell when onTap is null', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrapWithApp(
          const AppCard(
            child: Text('Statik Kart'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Statik Kart'), findsOneWidget);
      expect(find.byType(InkWell), findsNothing);
    });
  });

  group('AppButton', () {
    testWidgets('renders primary, secondary and destructive variants and fires tap', (
      WidgetTester tester,
    ) async {
      var primaryTapped = 0;
      var secondaryTapped = 0;
      var destructiveTapped = 0;

      await tester.pumpWidget(
        wrapWithApp(
          Column(
            children: [
              AppButton(
                label: 'Kaydet',
                variant: AppButtonVariant.primary,
                onPressed: () => primaryTapped++,
              ),
              AppButton(
                label: 'Vazgec',
                variant: AppButtonVariant.secondary,
                onPressed: () => secondaryTapped++,
              ),
              AppButton(
                label: 'Sil',
                variant: AppButtonVariant.destructive,
                onPressed: () => destructiveTapped++,
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kaydet'), findsOneWidget);
      expect(find.text('Vazgec'), findsOneWidget);
      expect(find.text('Sil'), findsOneWidget);

      final primaryBox = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.widgetWithText(AppButton, 'Kaydet'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final primaryDecoration = primaryBox.decoration as BoxDecoration;
      expect(primaryDecoration.color, AppColors.darkPrimary);

      final secondaryBox = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.widgetWithText(AppButton, 'Vazgec'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final secondaryDecoration = secondaryBox.decoration as BoxDecoration;
      expect(secondaryDecoration.color, AppColors.darkSurface);
      expect(secondaryDecoration.border, isNotNull);

      final destructiveBox = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.widgetWithText(AppButton, 'Sil'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final destructiveDecoration = destructiveBox.decoration as BoxDecoration;
      expect(
        destructiveDecoration.color,
        AppColors.darkDanger.withValues(alpha: 0.14),
      );

      await tester.tap(find.text('Kaydet'));
      await tester.tap(find.text('Vazgec'));
      await tester.tap(find.text('Sil'));
      await tester.pumpAndSettle();

      expect(primaryTapped, 1);
      expect(secondaryTapped, 1);
      expect(destructiveTapped, 1);
    });

    testWidgets('blocks tap and shows progress indicator when isLoading is true', (
      WidgetTester tester,
    ) async {
      var tapCount = 0;

      await tester.pumpWidget(
        wrapWithApp(
          AppButton(
            label: 'Gonder',
            isLoading: true,
            onPressed: () => tapCount++,
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      final inkWell = tester.widget<InkWell>(find.byType(InkWell));
      expect(inkWell.onTap, isNull);

      await tester.tap(find.byType(AppButton));
      await tester.pump();

      expect(tapCount, 0);
    });
  });

  group('AppTextField', () {
    testWidgets('renders label and displays validator error on invalid input', (
      WidgetTester tester,
    ) async {
      final formKey = GlobalKey<FormState>();

      await tester.pumpWidget(
        wrapWithApp(
          Form(
            key: formKey,
            child: AppTextField(
              label: 'E-posta',
              hint: 'ornek@astralift.com',
              validator: (value) {
                if (value == null || !value.contains('@')) {
                  return 'Gecerli bir e-posta girin';
                }
                return null;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('E-posta'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'hatali-girdi');
      expect(formKey.currentState!.validate(), isFalse);
      await tester.pumpAndSettle();

      expect(find.text('Gecerli bir e-posta girin'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'sporcu@astralift.com');
      expect(formKey.currentState!.validate(), isTrue);
      await tester.pumpAndSettle();

      expect(find.text('Gecerli bir e-posta girin'), findsNothing);
    });
  });

  group('AppEmptyState', () {
    testWidgets('renders title, subtitle and triggers optional action callback', (
      WidgetTester tester,
    ) async {
      var actionCount = 0;

      await tester.pumpWidget(
        wrapWithApp(
          AppEmptyState(
            title: 'Kayitli antrenman yok',
            subtitle: 'Ilk antrenmanini ekleyerek basla.',
            actionLabel: 'Antrenman Ekle',
            onAction: () => actionCount++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kayitli antrenman yok'), findsOneWidget);
      expect(find.text('Ilk antrenmanini ekleyerek basla.'), findsOneWidget);
      expect(find.text('Antrenman Ekle'), findsOneWidget);

      await tester.tap(find.text('Antrenman Ekle'));
      await tester.pumpAndSettle();

      expect(actionCount, 1);
    });
  });

  group('AppErrorState', () {
    testWidgets('renders message and triggers onRetry callback', (
      WidgetTester tester,
    ) async {
      var retryCount = 0;

      await tester.pumpWidget(
        wrapWithApp(
          AppErrorState(
            title: 'Veriler yuklenemedi',
            message: 'Lutfen internet baglantinizi kontrol edin.',
            onRetry: () => retryCount++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Veriler yuklenemedi'), findsOneWidget);
      expect(
        find.text('Lutfen internet baglantinizi kontrol edin.'),
        findsOneWidget,
      );
      expect(find.text('Tekrar Dene'), findsOneWidget);

      await tester.tap(find.text('Tekrar Dene'));
      await tester.pumpAndSettle();

      expect(retryCount, 1);
    });
  });

  group('AppSectionHeader', () {
    testWidgets('renders title, subtitle and triggers action callback', (
      WidgetTester tester,
    ) async {
      var actionTapped = 0;

      await tester.pumpWidget(
        wrapWithApp(
          AppSectionHeader(
            title: 'Haftalik Hacim',
            subtitle: 'Son 7 gunluk ilerleme',
            actionLabel: 'Tumunu Gor',
            onActionTap: () => actionTapped++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Haftalik Hacim'), findsOneWidget);
      expect(find.text('Son 7 gunluk ilerleme'), findsOneWidget);
      expect(find.text('Tumunu Gor'), findsOneWidget);

      await tester.tap(find.text('Tumunu Gor'));
      await tester.pumpAndSettle();

      expect(actionTapped, 1);
    });

    testWidgets('renders uppercase title when isUppercase is true', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrapWithApp(
          const AppSectionHeader(
            title: 'Antrenman Ozeti',
            isUppercase: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ANTRENMAN OZETI'), findsOneWidget);
    });
  });
}
