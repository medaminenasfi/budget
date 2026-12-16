import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_budget_manager/data/local/database.dart';
import 'package:smart_budget_manager/data/repositories/budget_repository.dart';

void main() {
  late AppDatabase db;
  late BudgetRepository repo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.seedCategories();
    repo = BudgetRepository(db);
  });

  tearDown(() => db.close());

  group('currency conversion', () {
    test('TND stays in millimes', () {
      expect(convertToTndMinor(12345, 'TND', 3.4), 12345);
    });

    test('EUR cents convert to TND millimes and back', () {
      // 10.00 EUR at 3.4 → 34.000 TND
      expect(convertToTndMinor(1000, 'EUR', 3.4), 34000);
      expect(convertFromTndMinor(34000, 'EUR', 3.4), 1000);
    });
  });

  group('dates', () {
    test('addMonthsClamped keeps the day inside the month', () {
      expect(addMonthsClamped(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 28));
      expect(
          addMonthsClamped(DateTime(2024, 2, 29), 12), DateTime(2025, 2, 28));
      expect(addMonthsClamped(DateTime(2026, 3, 15), 1), DateTime(2026, 4, 15));
    });

    test('weekOfMonthIndex buckets days into five weeks', () {
      expect(weekOfMonthIndex(DateTime(2026, 5, 1)), 0);
      expect(weekOfMonthIndex(DateTime(2026, 5, 8)), 1);
      expect(weekOfMonthIndex(DateTime(2026, 5, 28)), 3);
      expect(weekOfMonthIndex(DateTime(2026, 5, 31)), 4);
    });
  });

  group('recurring rules', () {
    test('inserts each missed occurrence once and links the rule', () async {
      await repo.addRecurringRule(
        title: 'Netflix',
        categoryType: 'monthly',
        subcategory: 'Subscriptions',
        amountMinor: 30000,
        currency: 'TND',
        frequency: 'monthly',
        nextDueDate: DateTime(2026, 1, 31),
      );

      final now = DateTime(2026, 3, 27);
      expect(await repo.processDueRecurringRules(now), 2); // Jan 31, Feb 28
      expect(await repo.processDueRecurringRules(now), 0); // no duplicates

      final rows = await db.select(db.budgetTransactions).get();
      expect(rows, hasLength(2));
      expect(rows.every((row) => row.recurringRuleId != null), isTrue);
      expect(rows.every((row) => row.notes == null), isTrue);
      expect(rows.map((row) => row.date),
          containsAll([DateTime(2026, 1, 31), DateTime(2026, 2, 28)]));

      final rule = (await repo.recurringRules()).single;
      expect(rule.nextDueDate, DateTime(2026, 3, 28));
    });

    test('auto-save rule funds the savings goal and logs contributions',
        () async {
      await repo.addSavingGoal(
          title: 'Laptop', amountMinor: 100000, currency: 'TND');
      final goal = (await repo.savingsRecords()).single;
      await repo.addRecurringRule(
        title: 'Auto-save',
        categoryType: 'savings',
        subcategory: '',
        amountMinor: 40000,
        currency: 'TND',
        frequency: 'monthly',
        nextDueDate: DateTime(2026, 1, 1),
        savingsGoalId: goal.id,
      );

      await repo.processDueRecurringRules(DateTime(2026, 3, 15));

      final updated = (await repo.savingsRecords()).single;
      // 40 + 40 + 20 (clamped to the 100 TND target)
      expect(
        fundedAmount(updated.notes,
            targetMinor: updated.amountMinor, completed: updated.isPurchased),
        100000,
      );
      expect(updated.isPurchased, isTrue);
      final log = await repo.contributions(goal.id);
      expect(log.map((entry) => entry.amountMinor), [20000, 40000, 40000]);
      // Auto-save never inserts expenses.
      expect(await repo.monthlyExpenses(DateTime(2026, 1)), isEmpty);
    });
  });

  group('budget alerts', () {
    test('reports monthly and trip budgets above the warning threshold',
        () async {
      final month = DateTime(2026, 6);
      await repo.setMonthlyBudget(amountMinor: 100000, period: month);
      await repo.addMonthlyExpense(
        title: 'Rent',
        subcategory: 'Rent / Housing',
        amountMinor: 85000,
        currency: 'TND',
        date: DateTime(2026, 6, 2),
      );
      await repo.addTrip(
        destination: 'Paris',
        startDate: DateTime(2026, 6, 10),
        endDate: DateTime(2026, 6, 15),
        budgetMinor: 50000,
      );

      var alerts = await repo.budgetAlerts(month);
      expect(alerts, hasLength(1));
      expect(alerts.single.key, 'monthly:2026-6');
      expect(alerts.single.percentUsed, 85);

      final trip = (await repo.trips()).single;
      await repo.addTravelExpense(
        tripId: trip.id,
        title: 'Hotel',
        subcategory: 'Hotel',
        amountMinor: 60000,
        currency: 'TND',
      );
      alerts = await repo.budgetAlerts(month);
      expect(alerts.map((alert) => alert.key),
          containsAll(['monthly:2026-6', 'trip:${trip.id}']));
      expect(await repo.budgetAlerts(month, warnPercent: 90), hasLength(1));
    });
  });

  group('debts', () {
    test('paying in full settles and can be logged as an expense', () async {
      await repo.addDebt(
        personName: 'Sami',
        direction: 'i_owe',
        amountMinor: 50000,
        currency: 'TND',
      );
      final debt = (await repo.debts()).single;
      await repo.payDebt(
        debt: debt,
        payMinor: 50000,
        recordAsExpenseTitle: 'Debt payment: Sami',
      );

      expect(await repo.debts(), isEmpty);
      final settled = (await repo.debts(settled: true)).single;
      expect(settled.originalAmountMinor, 50000);
      final expenses = await repo.monthlyExpenses(DateTime.now());
      expect(expenses.single.amountMinor, 50000);
    });
  });

  test('special purchase can be marked purchased', () async {
    await repo.addSpecialPurchase(
        title: 'Phone', amountMinor: 200000, currency: 'TND');
    final item = (await repo.specialPurchases()).single;
    await repo.setPurchased(item, true);
    final bought = (await repo.specialPurchases()).single;
    expect(bought.isPurchased, isTrue);
    expect(
      fundedAmount(bought.notes,
          targetMinor: bought.amountMinor, completed: bought.isPurchased),
      200000,
    );
    expect((await repo.contributions(item.id)).single.amountMinor, 200000);
  });

  test('migration helper keeps working on a fresh schema', () async {
    // Schema v7 creates the contributions table and the new columns.
    final columns = await db
        .customSelect("SELECT name FROM pragma_table_info('transactions')")
        .get();
    expect(columns.map((row) => row.read<String>('name')),
        contains('recurring_rule_id'));
    final count = await db
        .customSelect('SELECT COUNT(*) AS c FROM contributions')
        .map((row) => row.read<int>('c'))
        .getSingle();
    expect(count, 0);
  });
}
