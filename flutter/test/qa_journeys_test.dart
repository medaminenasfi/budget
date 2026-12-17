// QA widget & journey tests on the real app shell (isolated in-memory DB).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_budget_manager/data/demo/demo_data.dart';
import 'package:smart_budget_manager/data/local/database.dart';
import 'package:smart_budget_manager/logic/budget_providers.dart';
import 'package:smart_budget_manager/presentation/shell/main_shell.dart';

import 'support/test_app.dart';

void main() {
  late TestDatabases dbs;
  late UserProfile user;

  setUp(() async {
    stubPlugins();
    dbs = TestDatabases();
    user = await dbs.createUser();
  });

  // In-memory databases are dropped with the test; closing them after
  // widgets ran deadlocks drift's fake-async query queue.

  Future<void> tapFab(WidgetTester tester, String heroTag) async {
    await tester.tap(find.byWidgetPredicate(
        (w) => w is FloatingActionButton && w.heroTag == heroTag));
    await settle(tester);
  }

  Future<void> openPlanSection(WidgetTester tester, String label) async {
    await openTab(tester, 'Plans');
    await tester.tap(find.text(label).first);
    await settle(tester);
  }

  group('navigation', () {
    testWidgets('Scenario 5: every destination opens and back returns Home',
        (tester) async {
      setScreen(tester, const Size(390, 844));
      await pumpShell(tester, dbs, user);
      expect(find.textContaining('Hello, Lina'), findsOneWidget);

      await openTab(tester, 'Expenses');
      expect(
          find.byWidgetPredicate(
              (w) => w is FloatingActionButton && w.heroTag == 'fab-expenses'),
          findsOneWidget);

      await openTab(tester, 'Plans');
      for (final section in ['Purchases', 'Travel', 'Savings']) {
        await tester.tap(find.text(section).first);
        await settle(tester);
      }

      await openTab(tester, 'Settings');
      expect(find.text('Preferences'), findsOneWidget);

      // Android back from a tab goes Home instead of leaving the app.
      final handled = await tester.binding.handlePopRoute();
      await settle(tester);
      expect(handled, isTrue);
      expect(find.textContaining('Hello, Lina'), findsOneWidget);
    });

    testWidgets('Plans keeps the chosen section when switching tabs',
        (tester) async {
      setScreen(tester, const Size(390, 844));
      await pumpShell(tester, dbs, user);
      await openPlanSection(tester, 'Savings');
      await openTab(tester, 'Home');
      await openTab(tester, 'Plans');
      expect(
          find.byWidgetPredicate(
              (w) => w is FloatingActionButton && w.heroTag == 'fab-savings'),
          findsOneWidget);
    });

    testWidgets('compact navigation on a 320 px wide screen', (tester) async {
      setScreen(tester, const Size(320, 640));
      await pumpShell(tester, dbs, user);
      expect(tester.takeException(), isNull);
      await openTab(tester, 'Settings');
      expect(find.text('Preferences'), findsOneWidget);
    });
  });

  group('expenses', () {
    testWidgets('empty state on a fresh account', (tester) async {
      setScreen(tester, const Size(390, 844));
      await pumpShell(tester, dbs, user);
      await openTab(tester, 'Expenses');
      expect(find.text('No expenses yet. Add your first one.'), findsOneWidget);
    });

    testWidgets('error state when expenses cannot load', (tester) async {
      setScreen(tester, const Size(390, 844));
      await pumpShell(tester, dbs, user, overrides: [
        monthlyExpensesProvider
            .overrideWith((ref) => Future.error('disk I/O error')),
      ]);
      await openTab(tester, 'Expenses');
      expect(find.textContaining('disk I/O error'), findsWidgets);
    });

    testWidgets('form shows validation errors and stays open', (tester) async {
      setScreen(tester, const Size(390, 844));
      await pumpShell(tester, dbs, user);
      await openTab(tester, 'Expenses');
      await tapFab(tester, 'fab-expenses');
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(find.text('This field is required'), findsOneWidget);
      expect(find.text('Enter an amount greater than 0'), findsOneWidget);

      await enterField(tester, 'Amount (TND)', 'Infinity');
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Enter an amount greater than 0'), findsOneWidget);
      expect(await dbs.real.select(dbs.real.budgetTransactions).get(), isEmpty);
    });

    testWidgets(
        'Scenario 1: add expense → Home total → listed in Monthly Expenses',
        (tester) async {
      setScreen(tester, const Size(390, 844));
      await tester.runAsync(() async {
        await dbs.real.seedCategories();
        final now = DateTime.now();
        await BudgetRepositoryHelper.setBudget(
            dbs.real, 1000000, DateTime(now.year, now.month));
      });
      await pumpShell(tester, dbs, user);

      await openTab(tester, 'Expenses');
      await tapFab(tester, 'fab-expenses');
      await enterField(tester, 'Title', 'QA lunch');
      await enterField(tester, 'Amount (TND)', '45,5');
      await tester.tap(find.text('Save'));
      await settle(tester);

      expect(find.text('QA lunch'), findsOneWidget);
      expect(find.textContaining('45.500 TND'), findsWidgets);

      await openTab(tester, 'Home');
      // Headline totals are rounded to whole dinars.
      expect(find.text('46 TND'), findsOneWidget); // hero "spent"
      expect(find.textContaining('955 TND'), findsOneWidget); // left
    });

    testWidgets('search narrows the transaction list', (tester) async {
      setScreen(tester, const Size(390, 844));
      await tester.runAsync(() async {
        await DemoDataService(dbs.demo).ensureSeeded(profileId: user.id);
      });
      await pumpShell(tester, dbs, user, demoMode: true);
      await openTab(tester, 'Expenses');
      final container =
          ProviderScope.containerOf(tester.element(find.byType(MainShell)));
      container.read(selectedMonthProvider.notifier).state = DateTime(2026, 12);
      await settle(tester);

      await tester.enterText(
          find.byType(TextField).hitTestable().first, 'fuel');
      await settle(tester);
      expect(find.text('Fuel'), findsOneWidget);
      expect(find.text('Winter jacket'), findsNothing);

      await tester.enterText(find.byType(TextField).hitTestable().first, '');
      await settle(tester);
      await tester.scrollUntilVisible(find.text('Winter jacket'), 300,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('Winter jacket'), findsOneWidget);
    });
  });

  group('plans', () {
    testWidgets('Scenario 2: create savings goal → add money → progress',
        (tester) async {
      setScreen(tester, const Size(390, 844));
      await pumpShell(tester, dbs, user);
      await openPlanSection(tester, 'Savings');
      await tapFab(tester, 'fab-savings');
      await enterField(tester, 'Goal name', 'QA emergency fund');
      await enterField(tester, 'Goal amount (TND)', '2000');
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(find.text('QA emergency fund'), findsOneWidget);

      await tester.tap(find.text('Add money').first);
      await settle(tester);
      await enterField(tester, 'Amount (TND)', '500');
      await tester.tap(find.text('Add'));
      await settle(tester);

      final goal = await tester.runAsync(
          () => dbs.real.select(dbs.real.budgetTransactions).getSingle());
      expect(goal!.notes, 'saved:500000');
      expect(find.textContaining('25%'), findsWidgets);
      expect(find.textContaining('500.000 TND'), findsWidgets);
    });

    testWidgets('Scenario 4: create trip → add expense → remaining budget',
        (tester) async {
      setScreen(tester, const Size(390, 844));
      await pumpShell(tester, dbs, user);
      await openPlanSection(tester, 'Travel');
      await tapFab(tester, 'fab-travel');
      await enterField(tester, 'Destination', 'QA Djerba');
      await enterField(tester, 'Budget (TND)', '1200');
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(find.text('QA Djerba'), findsOneWidget);

      await tester.tap(find.text('QA Djerba'));
      await settle(tester);
      await tapFab(tester, 'fab-trip-details');
      await enterField(tester, 'Title', 'Hotel');
      await enterField(tester, 'Amount (TND)', '450');
      await tester.tap(find.text('Save'));
      await settle(tester);

      expect(find.textContaining('750 TND'), findsWidgets); // remaining
      final trips = await tester
          .runAsync(() => dbs.real.select(dbs.real.budgetTransactions).get());
      expect(trips!.single.convertedAmountMinor, 450000);
    });

    testWidgets('special purchase empty state then creation', (tester) async {
      setScreen(tester, const Size(390, 844));
      await pumpShell(tester, dbs, user);
      await openPlanSection(tester, 'Purchases');
      await tapFab(tester, 'fab-purchases');
      await enterField(tester, 'Item name', 'QA headphones');
      await enterField(tester, 'Target price (TND)', '800');
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(find.text('QA headphones'), findsOneWidget);
    });
  });

  group('demo mode', () {
    testWidgets('turning demo mode on shows sample data; off restores mine',
        (tester) async {
      setScreen(tester, const Size(390, 844));
      await tester.runAsync(() async {
        await BudgetRepositoryHelper.addExpense(dbs.real, 'My own expense');
      });
      await pumpShell(tester, dbs, user);
      await openTab(tester, 'Settings');

      final demoSwitch = find.byKey(const ValueKey('demo-mode-switch'));
      await tester.scrollUntilVisible(demoSwitch, 300,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(demoSwitch);
      await settle(tester);
      await tester.tap(find.text('Turn on'));
      await settle(tester);

      expect(find.text('Demo data'), findsOneWidget); // Home badge
      expect(find.textContaining('Hello, Sami'), findsOneWidget);

      await openTab(tester, 'Settings');
      await tester.scrollUntilVisible(demoSwitch, 300,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(demoSwitch);
      await settle(tester);
      await tester.tap(find.text('Turn off'));
      await settle(tester);
      expect(find.text('Demo data'), findsNothing);
      expect(find.textContaining('Hello, Lina'), findsOneWidget);

      // The user's own database was never modified by demo mode.
      final mine = await tester
          .runAsync(() => dbs.real.select(dbs.real.budgetTransactions).get());
      expect(mine!.map((e) => e.title), ['My own expense']);
    });
  });
}

/// Small direct-DB helpers for test setup.
class BudgetRepositoryHelper {
  static Future<void> setBudget(
      AppDatabase db, int amount, DateTime period) async {
    final monthly = await (db.select(db.categories)
          ..where((c) => c.type.equals('monthly')))
        .getSingle();
    await db.into(db.budgets).insert(BudgetsCompanion.insert(
          categoryId: monthly.id,
          amountMinor: amount,
          periodMonth: period.month,
          periodYear: period.year,
          periodStart: period,
        ));
  }

  static Future<void> addExpense(AppDatabase db, String title) async {
    await db.seedCategories();
    final monthly = await (db.select(db.categories)
          ..where((c) => c.type.equals('monthly')))
        .getSingle();
    await db.into(db.budgetTransactions).insert(
          BudgetTransactionsCompanion.insert(
            categoryId: monthly.id,
            title: title,
            amountMinor: 1000,
            convertedAmountMinor: 1000,
            date: DateTime.now(),
          ),
        );
  }
}
