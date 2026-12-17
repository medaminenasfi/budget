import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:smart_budget_manager/core/l10n.dart';
import 'package:smart_budget_manager/core/theme/app_theme.dart';
import 'package:smart_budget_manager/data/repositories/budget_repository.dart';
import 'package:smart_budget_manager/logic/budget_providers.dart';
import 'package:smart_budget_manager/presentation/widgets/charts.dart';

/// A localized app shell like the real one, in [locale].
Widget localizedApp(Widget home, {Locale locale = const Locale('en')}) {
  return ProviderScope(
    child: MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(body: home),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('formatAmount', () {
    test('formats TND in millimes', () {
      expect(formatAmount(1234567, 'TND'), '1,234.567 TND');
    });

    test('formats negative TND', () {
      expect(formatAmount(-500, 'TND'), '-0.500 TND');
    });

    test('converts TND millis to foreign currency via rate', () {
      // 3_400_000 millis TND at 3.4 TND/EUR → 1000.00 €
      expect(formatAmount(3400000, 'EUR', exchangeRate: 3.4), '1,000.00 €');
    });

    test('whole rounds headline totals to whole units', () {
      expect(formatAmount(2040516, 'TND', whole: true), '2,041 TND');
      expect(formatAmount(-400, 'TND', whole: true), '0 TND');
      expect(formatAmount(-1600, 'TND', whole: true), '-2 TND');
      expect(formatAmount(3400000, 'EUR', exchangeRate: 3.4, whole: true),
          '1,000 €');
    });
  });

  group('subtleTextColor', () {
    testWidgets('adapts to dark and light brightness', (tester) async {
      late Color light;
      late Color dark;
      await tester.pumpWidget(
        Consumer(builder: (context, _, __) {
          return MaterialApp(
            theme: buildAppTheme(Brightness.light),
            darkTheme: buildAppTheme(Brightness.dark),
            home: Builder(
              builder: (context) {
                light = subtleTextColor(context);
                return const SizedBox.shrink();
              },
            ),
          );
        }),
      );
      await tester.pumpWidget(
        MaterialApp(
          themeMode: ThemeMode.dark,
          theme: buildAppTheme(Brightness.light),
          darkTheme: buildAppTheme(Brightness.dark),
          home: Builder(
            builder: (context) {
              dark = subtleTextColor(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(light, isNot(dark));
    });
  });

  group('SixMonthTrendChart', () {
    testWidgets('renders six months of trend points', (tester) async {
      final now = DateTime.now();
      final points = [
        for (var i = 5; i >= 0; i--)
          TrendPoint(
            month: DateTime(now.year, now.month - i),
            totals: {
              'monthly': 100000 * (6 - i),
              'travel': 50000,
              'savings': 25000,
              'special': 0,
            },
          ),
      ];
      await tester.pumpWidget(localizedApp(SixMonthTrendChart(points: points)));
      await tester.pumpAndSettle();
      expect(find.text('Six-month trend'), findsOneWidget);
      // One localized legend label per tracked category type.
      expect(find.text('Monthly Expenses'), findsOneWidget);
      expect(find.text('Travel'), findsOneWidget);
    });

    testWidgets('is translated into French and Arabic (RTL)', (tester) async {
      final points = [
        TrendPoint(month: DateTime(2026, 1), totals: const {'monthly': 1000}),
      ];
      await tester.pumpWidget(localizedApp(SixMonthTrendChart(points: points),
          locale: const Locale('fr')));
      await tester.pumpAndSettle();
      expect(find.text('Tendance sur six mois'), findsOneWidget);
      expect(find.text('Dépenses mensuelles'), findsOneWidget);

      await tester.pumpWidget(localizedApp(SixMonthTrendChart(points: points),
          locale: const Locale('ar')));
      await tester.pumpAndSettle();
      expect(find.text('اتجاه الأشهر الستة'), findsOneWidget);
      final context = tester.element(find.byType(SixMonthTrendChart));
      expect(Directionality.of(context), TextDirection.rtl);
    });

    testWidgets('renders nothing without points', (tester) async {
      await tester
          .pumpWidget(localizedApp(const SixMonthTrendChart(points: [])));
      await tester.pumpAndSettle();
      expect(find.text('Six-month trend'), findsNothing);
    });
  });

  group('ThemeMode persistence', () {
    test('loads persisted dark mode and updates state', () async {
      SharedPreferences.setMockInitialValues({'app_theme_mode': 'dark'});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Instantiate the lazy notifier, then let the async prefs load finish.
      container.read(appThemeModeProvider.notifier);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(container.read(appThemeModeProvider), ThemeMode.dark);

      await container.read(appThemeModeProvider.notifier).setMode(
            ThemeMode.light,
          );
      expect(container.read(appThemeModeProvider), ThemeMode.light);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('app_theme_mode'), 'light');
    });
  });
}
