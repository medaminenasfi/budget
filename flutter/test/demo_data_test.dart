// Demo data: correct totals, no duplicates, isolated from the user's data.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_budget_manager/data/demo/demo_data.dart';
import 'package:smart_budget_manager/data/local/database.dart';
import 'package:smart_budget_manager/data/repositories/budget_repository.dart';

int tnd(DemoExpense e) =>
    convertToTndMinor(e.amountMinor, e.currency, DemoData.eurRate);

void main() {
  late AppDatabase db;
  late DemoDataService service;
  late BudgetRepository repo;

  setUp(() {
    db = AppDatabase.demo(NativeDatabase.memory());
    service = DemoDataService(db);
    repo = BudgetRepository(db);
  });
  tearDown(() => db.close());

  Future<Map<String, int>> rowCounts() async => {
        'transactions': (await db.select(db.budgetTransactions).get()).length,
        'contributions': (await db.select(db.contributions).get()).length,
        'trips': (await db.select(db.trips).get()).length,
        'budgets': (await db.select(db.budgets).get()).length,
        'rules': (await db.select(db.recurringRules).get()).length,
        'profiles': (await db.select(db.userProfiles).get()).length,
      };

  test('refuses to write into the real (non-demo) database', () async {
    final real = AppDatabase(NativeDatabase.memory());
    addTearDown(real.close);
    await real.seedCategories();
    await BudgetRepository(real).addMonthlyExpense(
      title: 'My own expense',
      subcategory: 'Other',
      amountMinor: 1000,
      currency: 'TND',
      date: DateTime(2026, 12, 1),
    );
    final realService = DemoDataService(real);
    expect(() => realService.ensureSeeded(), throwsStateError);
    expect(() => realService.reset(), throwsStateError);
    expect(await real.select(real.budgetTransactions).get(), hasLength(1));
  });

  test('seeding twice (app restart) never duplicates records', () async {
    await service.ensureSeeded(profileId: 7);
    final first = await rowCounts();
    await service.ensureSeeded(profileId: 7);
    await service.ensureSeeded(profileId: 7);
    expect(await rowCounts(), first);
    expect(first['profiles'], 1);
    expect(first['trips'], 3);
  });

  test('demo profile uses the signed-in user id and a fictional identity',
      () async {
    await service.ensureSeeded(profileId: 42);
    final profile = await (db.select(db.userProfiles)
          ..where((p) => p.id.equals(42)))
        .getSingle();
    expect(profile.name, DemoData.profileName);
    expect(profile.email, endsWith('@example.com'));
  });

  test('December dashboard totals are derived from the seeded expenses',
      () async {
    await service.ensureSeeded();
    final expected =
        DemoData.decemberExpenses.fold<int>(0, (s, e) => s + tnd(e));
    final monthly = (await repo.dashboardSummaries(DateTime(2026, 12)))
        .firstWhere((s) => s.category.type == 'monthly');
    expect(monthly.spentMinor, expected);
    expect(monthly.spentMinor, 2040516); // 2 040.516 TND
    expect(monthly.budgetMinor, 2500000);
    expect(monthly.remainingMinor, 459484);
    expect((monthly.spentMinor * 100 / monthly.budgetMinor!).round(), 82);

    final november = await repo.monthlyExpenses(DateTime(2026, 11));
    expect(november, hasLength(DemoData.novemberExpenses.length));
    expect(november.fold<int>(0, (s, e) => s + e.convertedAmountMinor),
        DemoData.novemberExpenses.fold<int>(0, (s, e) => s + tnd(e)));
  });

  test('goals: funded amount equals the sum of the saving log', () async {
    await service.ensureSeeded();
    final goals = [
      ...await repo.savingsRecords(),
      ...await repo.specialPurchases(),
    ];
    expect(
        goals,
        hasLength(
            DemoData.savingsGoals.length + DemoData.specialPurchases.length));
    for (final goal in goals) {
      final log = await repo.contributions(goal.id);
      final funded = fundedAmount(goal.notes,
          targetMinor: goal.amountMinor, completed: goal.isPurchased);
      expect(funded, log.fold<int>(0, (s, e) => s + e.amountMinor),
          reason: goal.title);
      expect(goal.isPurchased, funded == goal.amountMinor, reason: goal.title);
    }

    final percents = {
      for (final g in goals)
        g.title: (fundedAmount(g.notes,
                    targetMinor: g.amountMinor, completed: g.isPurchased) *
                100 /
                g.amountMinor)
            .round(),
    };
    expect(percents, {
      'Emergency fund': 62,
      'Car down payment': 25,
      'Summer holiday 2027': 70,
      'Laptop for work': 63,
      'Washing machine': 100,
      'Noise-cancelling headphones': 40,
      'New smartphone': 13,
    });

    final savings = await repo.savingsSummary();
    expect(savings.budgetMinor, 28000000);
    expect(savings.spentMinor, 6200000 + 3750000 + 2100000);
  });

  test('trips: spent and remaining match the seeded expenses', () async {
    await service.ensureSeeded();
    final trips = {
      for (final t in await repo.tripsWithProgress()) t.trip.destination: t,
    };
    for (final demo in DemoData.trips) {
      final progress = trips[demo.destination]!;
      expect(progress.budgetMinor, demo.budgetMinor);
      expect(progress.spentMinor,
          demo.expenses.fold<int>(0, (s, e) => s + tnd(e)));
    }
    expect(trips['Tozeur & Douz']!.remainingMinor, 101000);
    expect(trips['Hammamet & Nabeul']!.remainingMinor, 428500);
    expect(trips['Istanbul']!.spentMinor, 1380000 + 1428000); // 420 € × 3.4
  });

  test('recurring rules are not due in December: no extra records', () async {
    await service.ensureSeeded();
    final before = await rowCounts();
    expect(await repo.processDueRecurringRules(DateTime(2026, 12, 16)), 0);
    expect(await rowCounts(), before);
  });

  test('reset restores the original sample data after edits', () async {
    await service.ensureSeeded(profileId: 1);
    final original = await rowCounts();
    final first = (await repo.monthlyExpenses(DateTime(2026, 12))).first;
    await repo.deleteExpense(first.id);
    await repo.addTrip(
      destination: 'Extra',
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2026, 12, 2),
      budgetMinor: 1000,
    );
    expect(await rowCounts(), isNot(original));

    await service.reset(profileId: 1);
    expect(await rowCounts(), original);
    expect(await service.isSeeded(), isTrue);
  });
}
