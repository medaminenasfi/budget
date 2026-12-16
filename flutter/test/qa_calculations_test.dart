// QA unit tests: financial calculations, aggregation, progress, validation,
// and regression tests for bugs found in the QA audit (see reports/QA_REPORT.md).
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart' show DateTimeRange;
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_budget_manager/data/local/database.dart';
import 'package:smart_budget_manager/data/repositories/budget_repository.dart';
import 'package:smart_budget_manager/logic/budget_providers.dart';
import 'package:smart_budget_manager/presentation/widgets/charts.dart';

BudgetTransaction tx(int id, String title, int amount, DateTime date,
        {String? sub, String currency = 'TND'}) =>
    BudgetTransaction(
      id: id,
      categoryId: 1,
      title: title,
      subcategory: sub,
      amountMinor: amount,
      currency: currency,
      convertedAmountMinor: amount,
      exchangeRate: 1,
      date: date,
      isPurchased: false,
      isRecurring: false,
    );

void main() {
  late AppDatabase db;
  late BudgetRepository repo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.seedCategories();
    repo = BudgetRepository(db);
  });
  tearDown(() => db.close());

  Future<void> expense(String title, int amount, DateTime date,
          {String sub = 'Groceries', String currency = 'TND'}) =>
      repo.addMonthlyExpense(
        title: title,
        subcategory: sub,
        amountMinor: amount,
        currency: currency,
        date: date,
      );

  group('monthly totals', () {
    test('sums only the selected month', () async {
      await expense('A', 10000, DateTime(2026, 12, 1));
      await expense('B', 25500, DateTime(2026, 12, 31, 23, 59));
      await expense('C', 99000, DateTime(2026, 11, 30, 23, 59));
      final dec = await repo.monthlyExpenses(DateTime(2026, 12));
      expect(dec.map((e) => e.title), unorderedEquals(['A', 'B']));
    });

    test('BUG-01: an expense at 00:00 on the 1st belongs to one month only',
        () async {
      await expense('New year', 50000, DateTime(2027, 1, 1));
      final dec = await repo.monthlyExpenses(DateTime(2026, 12));
      final jan = await repo.monthlyExpenses(DateTime(2027, 1));
      expect(dec, isEmpty);
      expect(jan, hasLength(1));

      final summaries = await repo.dashboardSummaries(DateTime(2026, 12));
      final monthly = summaries.firstWhere((s) => s.category.type == 'monthly');
      expect(monthly.spentMinor, 0);
    });

    test('remaining budget = budget - spent, negative when over', () async {
      await repo.setMonthlyBudget(
          amountMinor: 100000, period: DateTime(2026, 12));
      await expense('A', 40000, DateTime(2026, 12, 3));
      var monthly = (await repo.dashboardSummaries(DateTime(2026, 12)))
          .firstWhere((s) => s.category.type == 'monthly');
      expect(monthly.budgetMinor, 100000);
      expect(monthly.remainingMinor, 60000);

      await expense('B', 75000, DateTime(2026, 12, 4));
      monthly = (await repo.dashboardSummaries(DateTime(2026, 12)))
          .firstWhere((s) => s.category.type == 'monthly');
      expect(monthly.remainingMinor, -15000);
    });

    test('foreign-currency expenses convert to TND with the stored rate',
        () async {
      await repo.setExchangeRate(currency: 'EUR', rate: 3.4);
      await expense('Streaming', 499, DateTime(2026, 12, 10), currency: 'EUR');
      final dec = await repo.monthlyExpenses(DateTime(2026, 12));
      expect(dec.single.convertedAmountMinor, 16966); // 4.99 € × 3.4
    });

    test('edit and delete update the month total', () async {
      await expense('A', 40000, DateTime(2026, 12, 3));
      final item = (await repo.monthlyExpenses(DateTime(2026, 12))).single;
      await repo.updateMonthlyExpense(
        id: item.id,
        title: 'A2',
        subcategory: 'Health',
        amountMinor: 12500,
        currency: 'TND',
        date: DateTime(2026, 12, 4),
      );
      final edited = (await repo.monthlyExpenses(DateTime(2026, 12))).single;
      expect(edited.title, 'A2');
      expect(edited.subcategory, 'Health');
      expect(edited.convertedAmountMinor, 12500);
      await repo.deleteExpense(item.id);
      expect(await repo.monthlyExpenses(DateTime(2026, 12)), isEmpty);
    });
  });

  group('aggregation', () {
    final items = [
      tx(1, 'Market', 30000, DateTime(2026, 12, 2), sub: 'Groceries'),
      tx(2, 'Fuel', 70000, DateTime(2026, 12, 6), sub: 'Transport'),
      tx(3, 'Super', 20000, DateTime(2026, 12, 9), sub: 'Groceries'),
      tx(4, 'Misc', 5000, DateTime(2026, 12, 22), sub: '  '),
      tx(5, 'Late', 1000, DateTime(2026, 12, 31), sub: null),
    ];

    test('category totals, largest first, blanks grouped', () {
      final byCategory = spendingByCategory(items);
      expect(byCategory.map((e) => e.key).toList(),
          ['Transport', 'Groceries', null]);
      expect(byCategory.map((e) => e.value).toList(), [70000, 50000, 6000]);
    });

    test('weekly buckets: 1-7, 8-14, 15-21, 22-28, 29+', () {
      expect(spendingByWeek(items), [100000, 20000, 0, 5000, 1000]);
      expect(spendingByWeek(items).reduce((a, b) => a + b),
          items.fold<int>(0, (s, e) => s + e.convertedAmountMinor));
    });
  });

  group('search & filters', () {
    final items = [
      tx(1, 'Weekly market', 30000, DateTime(2026, 12, 2), sub: 'Groceries'),
      tx(2, 'Fuel', 70000, DateTime(2026, 12, 6), sub: 'Transport'),
      tx(3, 'Cinema', 28000, DateTime(2026, 12, 15),
          sub: 'Entertainment', currency: 'EUR'),
    ];

    test('search matches title or category, case-insensitive', () {
      expect(filterTransactions(items, query: 'MARK').single.id, 1);
      expect(filterTransactions(items, query: 'transp').single.id, 2);
      expect(filterTransactions(items, query: 'zzz'), isEmpty);
    });

    test('category, currency, amount and date filters combine', () {
      expect(filterTransactions(items, subcategory: 'Transport').single.id, 2);
      expect(filterTransactions(items, currency: 'EUR').single.id, 3);
      expect(
          filterTransactions(items, minTndMinor: 28000, maxTndMinor: 30000)
              .map((e) => e.id),
          [1, 3]);
      expect(
          filterTransactions(items,
                  dateRange: DateTimeRange(
                      start: DateTime(2026, 12, 6),
                      end: DateTime(2026, 12, 15)))
              .map((e) => e.id),
          [2, 3]);
    });
  });

  group('savings & purchase progress', () {
    test('contributions add up, clamp at the target and complete the goal',
        () async {
      await repo.addSavingGoal(
          title: 'Emergency', amountMinor: 1000000, currency: 'TND');
      var goal = (await repo.savingsRecords()).single;
      await repo.contributeToSaving(item: goal, addMinor: 250000);
      goal = (await repo.savingsRecords()).single;
      expect(
          fundedAmount(goal.notes,
              targetMinor: goal.amountMinor, completed: goal.isPurchased),
          250000);
      expect(goal.isPurchased, isFalse);

      final summary = await repo.savingsSummary();
      expect(summary.spentMinor, 250000);
      expect(summary.remainingMinor, 750000);

      // Over-contribution is capped at the target and logged as the
      // amount actually added.
      await repo.contributeToSaving(item: goal, addMinor: 900000);
      goal = (await repo.savingsRecords()).single;
      expect(goal.isPurchased, isTrue);
      final log = await repo.contributions(goal.id);
      expect(log.map((e) => e.amountMinor), unorderedEquals([250000, 750000]));
    });

    test('special purchase: funding, remaining and mark as bought', () async {
      await repo.addSpecialPurchase(
          title: 'Laptop', amountMinor: 4200000, currency: 'TND');
      var item = (await repo.specialPurchases()).single;
      await repo.contributeToSpecialPurchase(item: item, addMinor: 1200000);
      final summary = (await repo.dashboardSummaries(DateTime(2026, 12)))
          .firstWhere((s) => s.category.type == 'special');
      expect(summary.budgetMinor, 4200000);
      expect(summary.spentMinor, 1200000);
      expect(summary.remainingMinor, 3000000);

      item = (await repo.specialPurchases()).single;
      await repo.setPurchased(item, true);
      item = (await repo.specialPurchases()).single;
      expect(item.isPurchased, isTrue);
      expect(
          fundedAmount(item.notes,
              targetMinor: item.amountMinor, completed: item.isPurchased),
          4200000);
    });
  });

  group('travel', () {
    test('remaining trip budget = budget - expenses', () async {
      await repo.addTrip(
        destination: 'Djerba',
        startDate: DateTime(2026, 12, 18),
        endDate: DateTime(2026, 12, 22),
        budgetMinor: 1200000,
      );
      final trip = (await repo.trips()).single;
      await repo.addTravelExpense(
          tripId: trip.id,
          title: 'Hotel',
          subcategory: 'Hotel',
          amountMinor: 540000,
          currency: 'TND');
      await repo.addTravelExpense(
          tripId: trip.id,
          title: 'Ferry',
          subcategory: 'Tickets',
          amountMinor: 70000,
          currency: 'TND');
      final progress = (await repo.tripsWithProgress()).single;
      expect(progress.spentMinor, 610000);
      expect(progress.remainingMinor, 590000);

      await repo.updateTrip(
        trip: trip,
        destination: 'Djerba',
        startDate: trip.startDate,
        endDate: trip.endDate,
        budgetMinor: 1500000,
      );
      expect((await repo.tripsWithProgress()).single.remainingMinor, 890000);
    });

    test('BUG-05: budget alerts skip trips that already ended', () async {
      for (final (name, start, end) in [
        ('Past', DateTime(2026, 11, 6), DateTime(2026, 11, 9)),
        ('Now', DateTime(2026, 12, 14), DateTime(2026, 12, 19)),
      ]) {
        await repo.addTrip(
            destination: name,
            startDate: start,
            endDate: end,
            budgetMinor: 1000);
        final trip =
            (await repo.trips()).firstWhere((t) => t.destination == name);
        await repo.addTravelExpense(
            tripId: trip.id,
            title: 'x',
            subcategory: 'Hotel',
            amountMinor: 950,
            currency: 'TND');
      }
      final alerts = await repo.budgetAlerts(DateTime(2026, 12, 16, 10));
      expect(alerts.map((a) => a.tripName), ['Now']);
      // The last day of a trip still counts as active.
      final lastDay = await repo.budgetAlerts(DateTime(2026, 12, 19, 22));
      expect(lastDay.map((a) => a.tripName), ['Now']);
    });

    test('BUG-02: two trips starting the same day can both be created',
        () async {
      for (final destination in ['Sousse', 'Monastir']) {
        await repo.addTrip(
          destination: destination,
          startDate: DateTime(2026, 12, 20),
          endDate: DateTime(2026, 12, 23),
          budgetMinor: 500000,
        );
      }
      final trips = await repo.tripsWithProgress();
      expect(trips, hasLength(2));
      expect(trips.map((t) => t.budgetMinor), [500000, 500000]);
    });

    test('deleting a trip removes its budget and expenses', () async {
      await repo.addTrip(
        destination: 'Tabarka',
        startDate: DateTime(2026, 7, 1),
        endDate: DateTime(2026, 7, 3),
        budgetMinor: 300000,
      );
      final trip = (await repo.trips()).single;
      await repo.addTravelExpense(
          tripId: trip.id,
          title: 'Hotel',
          subcategory: 'Hotel',
          amountMinor: 1000,
          currency: 'TND');
      await repo.deleteTrip(trip);
      expect(await repo.trips(), isEmpty);
      expect(await db.select(db.budgetTransactions).get(), isEmpty);
      expect(
          await (db.select(db.budgets)
                ..where((b) => b.id.equals(trip.budgetId)))
              .get(),
          isEmpty);
    });
  });

  group('debt balances (repository only — the Debt Tracker UI was removed)',
      () {
    test('partial payment reduces the balance; overpayment settles at 0',
        () async {
      await repo.addDebt(
          personName: 'Karim',
          direction: 'i_owe',
          amountMinor: 500000,
          currency: 'TND');
      var debt = (await repo.debts()).single;
      await repo.payDebt(debt: debt, payMinor: 150000);
      debt = (await repo.debts()).single;
      expect(debt.amountMinor, 350000);
      expect(debt.originalAmountMinor, 500000);

      await repo.payDebt(debt: debt, payMinor: 999999);
      expect(await repo.debts(), isEmpty);
      final settled = (await repo.debts(settled: true)).single;
      expect(settled.amountMinor, 0);
    });
  });

  group('input validation', () {
    test('parses comma and dot decimals into minor units', () {
      expect(parseCurrencyMinor('12,5', 'TND'), 12500);
      expect(parseCurrencyMinor(' 7.25 ', 'EUR'), 725);
      expect(parseCurrencyMinor('0.0005', 'TND'), 1);
    });

    test('rejects text, empty input', () {
      expect(parseCurrencyMinor('', 'TND'), isNull);
      expect(parseCurrencyMinor('abc', 'TND'), isNull);
      expect(parseCurrencyMinor('12.5.3', 'TND'), isNull);
    });

    test(
        'BUG-03: NaN, Infinity and huge values are rejected instead of '
        'throwing', () {
      expect(parseCurrencyMinor('NaN', 'TND'), isNull);
      expect(parseCurrencyMinor('Infinity', 'TND'), isNull);
      expect(parseCurrencyMinor('1e400', 'TND'), isNull);
      expect(parseCurrencyMinor('2000000000', 'TND'), isNull);
      expect(parseCurrencyMinor('999999999', 'TND'), 999999999000);
    });

    test('formats large amounts without precision loss', () {
      expect(formatAmount(999999999000, 'TND'), '999999999.000 TND');
      expect(minorToInput(1234567, 'TND'), '1234.567');
      expect(minorToInput(1999, 'EUR'), '19.99');
    });
  });

  test('goal funding notes are read safely', () {
    expect(fundedAmount(null, targetMinor: 100, completed: false), 0);
    expect(fundedAmount(null, targetMinor: 100, completed: true), 100);
    expect(fundedAmount('saved:150', targetMinor: 100, completed: false), 100);
    expect(writeFundedAmount(42), 'saved:42');
  });

  test('a manual BudgetTransaction row stays insertable (schema sanity)',
      () async {
    final category = await (db.select(db.categories)
          ..where((c) => c.type.equals('monthly')))
        .getSingle();
    await db.into(db.budgetTransactions).insert(
          BudgetTransactionsCompanion.insert(
            categoryId: category.id,
            title: 'x',
            amountMinor: 1,
            convertedAmountMinor: 1,
            date: DateTime(2026, 12, 1),
            subcategory: const Value('Other'),
          ),
        );
    expect(await repo.monthlyExpenses(DateTime(2026, 12)), hasLength(1));
  });
}
