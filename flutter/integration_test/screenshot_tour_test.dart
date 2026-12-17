// Visual QA tour on a real device: walks every major screen with demo data,
// edge-case data (huge amounts, long text) and empty data, in light and dark
// mode, saving screenshots and failing on any layout/overflow error.
//
//   flutter drive --driver=test_driver/integration_test.dart \
//     --target=integration_test/screenshot_tour_test.dart \
//     --dart-define=QA_SIZE=390x844 -d <device>
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:smart_budget_manager/data/demo/demo_data.dart';
import 'package:smart_budget_manager/data/local/database.dart';
import 'package:smart_budget_manager/data/repositories/budget_repository.dart';
import 'package:smart_budget_manager/data/repositories/settings_repository.dart';
import 'package:smart_budget_manager/presentation/screens/auth/auth_screens.dart';
import 'package:smart_budget_manager/presentation/screens/auth/lock_screen.dart';
import 'package:smart_budget_manager/presentation/screens/settings/exchange_rates_screen.dart';
import 'package:smart_budget_manager/presentation/screens/settings/recurring_rules_screen.dart';
import 'package:smart_budget_manager/presentation/shell/main_shell.dart';

import '../test/support/test_app.dart';

const sizeLabel = String.fromEnvironment('QA_SIZE', defaultValue: 'device');

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('screenshot tour', (tester) async {
    stubPlugins();
    final errors = <String>[];
    final keyboardIssues = <String>[];
    final originalOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      errors.add('${details.exceptionAsString().split('\n').first} '
          '(${details.context?.toDescription() ?? ''})');
    };
    try {
      await binding.convertFlutterSurfaceToImage();

      var currentScreen = '';
      Future<void> shot(String name) async {
        currentScreen = name;
        await settle(tester);
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 400)));
        await tester.pump();
        final before = errors.length;
        await binding.takeScreenshot('${sizeLabel}__$name');
        if (errors.length > before) {
          // ignore: avoid_print
          print('QA layout error on $currentScreen: ${errors.last}');
        }
      }

      // The system keyboard is not part of Flutter's screenshot, so measure
      // it: it must open, and the focused field must stay above it.
      Future<void> checkKeyboard(String name) async {
        final view = tester.view;
        var inset = 0.0;
        for (var i = 0; i < 30 && inset == 0; i++) {
          await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 100)));
          await tester.pump();
          inset = view.viewInsets.bottom / view.devicePixelRatio;
        }
        await settle(tester);
        final height = view.physicalSize.height / view.devicePixelRatio;
        final field = FocusManager.instance.primaryFocus?.rect;
        // ignore: avoid_print
        print('QA keyboard $name: inset=${inset.toStringAsFixed(0)} '
            'field bottom=${field?.bottom.toStringAsFixed(0)} '
            'visible to=${(height - inset).toStringAsFixed(0)}');
        if (inset == 0) {
          keyboardIssues.add('$name: soft keyboard did not open');
        } else if (field == null || field.bottom > height - inset + 0.5) {
          keyboardIssues.add('$name: focused field is under the keyboard');
        }
      }

      Future<void> scrollDown(double by) async {
        await tester.drag(
            find.byType(Scrollable).hitTestable().first, Offset(0, -by));
        await settle(tester);
      }

      Future<void> tapFab(String heroTag) async {
        await tester.tap(find.byWidgetPredicate(
            (w) => w is FloatingActionButton && w.heroTag == heroTag));
        await settle(tester);
      }

      Future<void> plans(String section) async {
        await openTab(tester, 'Plans');
        await tester.tap(find.text(section).hitTestable().first);
        await settle(tester);
      }

      Future<void> tourMain(String prefix, {bool forms = false}) async {
        await shot('${prefix}home');
        await scrollDown(2000);
        await shot('${prefix}home_bottom');

        await openTab(tester, 'Expenses');
        await shot('${prefix}expenses');
        await scrollDown(700);
        await shot('${prefix}expenses_transactions');
        await scrollDown(3000);
        await shot('${prefix}expenses_bottom');

        await plans('Purchases');
        await shot('${prefix}plans_purchases');
        await plans('Travel');
        await shot('${prefix}plans_travel');
        final trip = find.text('Hammamet & Nabeul');
        if (trip.evaluate().isNotEmpty) {
          await tester.tap(trip.hitTestable().first);
          await settle(tester);
          await shot('${prefix}trip_details');
          await tester.pageBack();
          await settle(tester);
        }
        await plans('Savings');
        await shot('${prefix}plans_savings');

        await openTab(tester, 'Settings');
        await shot('${prefix}settings');
        await scrollDown(3000);
        await shot('${prefix}settings_bottom');

        if (forms) {
          await openTab(tester, 'Expenses');
          await scrollDown(-6000); // back to the top
          await tester.tap(find.byTooltip('Filters'));
          await settle(tester);
          await shot('${prefix}expenses_filters');
          await tester.tap(find.byTooltip('Filters'));
          await settle(tester);

          // Real soft keyboard over the add-expense form.
          binding.testTextInput.unregister();
          await tapFab('fab-expenses');
          await tester.tap(find.widgetWithText(TextField, 'Title'));
          await checkKeyboard('${prefix}add_expense title');
          await shot('${prefix}add_expense_keyboard');
          // The last field of the form, lowest on screen.
          final fields = find.descendant(
              of: find.byType(Dialog), matching: find.byType(TextField));
          await tester.tap(fields.last);
          await checkKeyboard('${prefix}add_expense last field');
          await shot('${prefix}add_expense_keyboard_last');
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 800)));
          await tester.tap(find.text('Save'));
          await shot('${prefix}add_expense_validation');
          await tester.tap(find.text('Cancel'));
          await settle(tester);
          binding.testTextInput.register();
        }
        await openTab(tester, 'Home');
      }

      // 1. Demo data, light mode (+ forms).
      var dbs = TestDatabases();
      var user = (await tester.runAsync(() async {
        final u = await dbs.createUser();
        await DemoDataService(dbs.demo).ensureSeeded(profileId: u.id);
        return u;
      }))!;
      await pumpShell(tester, dbs, user, demoMode: true);
      await tourMain('', forms: true);

      // 2. Demo data, dark mode.
      await tester.pumpWidget(const SizedBox());
      await pumpShell(tester, dbs, user,
          demoMode: true, themeMode: ThemeMode.dark);
      await tourMain('dark_');

      // 3. Edge cases: huge amounts and long descriptions.
      await tester.pumpWidget(const SizedBox());
      dbs = TestDatabases();
      user = (await tester.runAsync(() async {
        final u = await dbs.createUser();
        await _seedEdgeCases(dbs.real);
        return u;
      }))!;
      await pumpShell(tester, dbs, user);
      await shot('edge_home');
      await openTab(tester, 'Expenses');
      await scrollDown(700);
      await shot('edge_expenses');
      await plans('Purchases');
      await shot('edge_plans_purchases');
      await plans('Travel');
      await shot('edge_plans_travel');
      await plans('Savings');
      await shot('edge_plans_savings');

      // 4. Empty states on a fresh account.
      await tester.pumpWidget(const SizedBox());
      dbs = TestDatabases();
      user = (await tester.runAsync(dbs.createUser))!;
      await pumpShell(tester, dbs, user);
      await shot('empty_home');
      await openTab(tester, 'Expenses');
      await shot('empty_expenses');
      await plans('Purchases');
      await shot('empty_plans_purchases');
      await plans('Travel');
      await shot('empty_plans_travel');
      await plans('Savings');
      await shot('empty_plans_savings');

      // 5. Sign-in flow screens, with the real soft keyboard.
      await tester.pumpWidget(const SizedBox());
      await pumpShell(tester, dbs, user, home: const OnboardingScreen());
      await shot('auth_onboarding');
      binding.testTextInput.unregister();
      await tester.tap(find.byKey(const ValueKey('signup-confirm')));
      await checkKeyboard('sign-up confirm password');
      await shot('auth_onboarding_keyboard');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 800)));
      binding.testTextInput.register();
      await tester.pumpWidget(const SizedBox());
      await pumpShell(tester, dbs, user, home: const LoginScreen());
      await shot('auth_login');
      // PIN goes to the mocked secure storage only.
      await tester.runAsync(() => SettingsRepository(dbs.real).setPin('2468'));
      await pumpShell(tester, dbs, user,
          home: LockScreen(navigatorKey: GlobalKey<NavigatorState>()));
      await shot('auth_lock');
      await tester.pumpWidget(const SizedBox());

      // 6. Settings sub-screens with demo data.
      dbs = TestDatabases();
      user = (await tester.runAsync(() async {
        final u = await dbs.createUser();
        await DemoDataService(dbs.demo).ensureSeeded(profileId: u.id);
        return u;
      }))!;
      for (final (label, name, screen) in [
        ('Recurring expenses', 'settings_recurring', RecurringRulesScreen),
        ('Exchange rates', 'settings_exchange_rates', ExchangeRatesScreen),
      ]) {
        // A fresh shell for each sub-screen.
        await tester.pumpWidget(const SizedBox());
        await pumpShell(tester, dbs, user, demoMode: true);
        await openTab(tester, 'Settings');
        await tester.scrollUntilVisible(find.text(label), 200,
            scrollable: find.byType(Scrollable).hitTestable().first);
        // Centre the tile so the tap is not under the pinned header.
        await tester.runAsync(() => Scrollable.ensureVisible(
            tester.element(find.text(label)),
            alignment: 0.5));
        await settle(tester);
        await tester.tap(find.text(label));
        await settle(tester);
        expect(find.byType(screen), findsOneWidget);
        await shot(name);
      }

      // 7. French and Arabic (right-to-left), light mode, demo data.
      for (final locale in ['fr', 'ar']) {
        await tester.pumpWidget(const SizedBox());
        await pumpShell(tester, dbs, user, demoMode: true, locale: locale);
        await shot('${locale}_home');
        await scrollDown(2000);
        await shot('${locale}_home_bottom');
        for (final (icon, name) in [
          (Icons.receipt_long_outlined, 'expenses'),
          (Icons.flag_outlined, 'plans'),
          (Icons.settings_outlined, 'settings'),
        ]) {
          await tester.tap(find.descendant(
              of: find.byType(AppBottomNavigation),
              matching: find.byIcon(icon)));
          await settle(tester);
          await shot('${locale}_$name');
        }
        await scrollDown(3000);
        await shot('${locale}_settings_bottom');
        await tester.pumpWidget(const SizedBox());
        await pumpShell(tester, dbs, user,
            home: const OnboardingScreen(), locale: locale);
        await shot('${locale}_auth_onboarding');
        await pumpShell(tester, dbs, user,
            home: const LoginScreen(), locale: locale);
        await shot('${locale}_auth_login');
      }
      await tester.pumpWidget(const SizedBox());
    } catch (error, stack) {
      // ignore: avoid_print
      print('QA tour failure: $error\n$stack');
      rethrow;
    } finally {
      FlutterError.onError = originalOnError;
    }
    // ignore: avoid_print
    print('QA tour $sizeLabel: ${errors.length} layout error(s)');
    // ignore: avoid_print
    print('QA tour $sizeLabel: ${keyboardIssues.length} keyboard issue(s)');
    expect(errors, isEmpty, reason: errors.join('\n'));
    expect(keyboardIssues, isEmpty, reason: keyboardIssues.join('\n'));
  });
}

const _longTitle = 'Annual home insurance renewal including fire, water damage '
    'and theft coverage for the apartment';

Future<void> _seedEdgeCases(AppDatabase db) async {
  final repo = BudgetRepository(db);
  final now = DateTime.now();
  final month = DateTime(now.year, now.month);
  await repo.setMonthlyBudget(amountMinor: 999999999000, period: month);
  await repo.addMonthlyExpense(
    title: _longTitle,
    subcategory: 'Bills & Utilities',
    amountMinor: 987654321999,
    currency: 'TND',
    date: DateTime(now.year, now.month, now.day),
  );
  await repo.addMonthlyExpense(
    title: 'Coffee',
    subcategory: 'Food & Dining',
    amountMinor: 1,
    currency: 'TND',
    date: DateTime(now.year, now.month, now.day),
  );
  await repo.addSpecialPurchase(
      title: _longTitle, amountMinor: 999999999000, currency: 'TND');
  await repo.addSavingGoal(
      title: 'Retirement fund for a very long and comfortable life',
      amountMinor: 999999999000,
      currency: 'TND');
  final goal = (await repo.savingsRecords()).single;
  await repo.contributeToSaving(item: goal, addMinor: 123456789123);
  await repo.addTrip(
    destination: 'Round-the-world trip through South America, Asia and Oceania',
    startDate: DateTime(now.year, now.month, 1),
    endDate: DateTime(now.year, now.month, 28),
    budgetMinor: 999999999000,
  );
  final trip = (await repo.trips()).single;
  await repo.addTravelExpense(
    tripId: trip.id,
    title: _longTitle,
    subcategory: 'Hotel',
    amountMinor: 999999999999,
    currency: 'TND',
    date: DateTime(now.year, now.month, 2),
  );
  await db.into(db.exchangeRates).insert(ExchangeRatesCompanion.insert(
        targetCurrency: 'EUR',
        rate: 3.4,
        updatedAt: now,
        baseCurrency: const Value('TND'),
      ));
}
