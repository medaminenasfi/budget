import 'package:drift/drift.dart';

import '../local/database.dart';
import '../repositories/budget_repository.dart';

/// One sample expense (amount in the currency's minor units).
class DemoExpense {
  const DemoExpense(this.title, this.subcategory, this.amountMinor, this.date,
      {this.currency = 'TND'});

  final String title;
  final String subcategory;
  final int amountMinor;
  final DateTime date;
  final String currency;
}

/// One sample savings goal or special purchase with its funding history.
class DemoGoal {
  const DemoGoal(this.title, this.targetMinor, this.created, this.contributions,
      {this.currency = 'TND'});

  final String title;
  final int targetMinor;
  final DateTime created;
  final String currency;

  /// (date, amount in the goal currency's minor units).
  final List<(DateTime, int)> contributions;

  int get fundedMinor => contributions.fold(0, (sum, entry) => sum + entry.$2);
}

/// One sample trip with its expenses.
class DemoTrip {
  const DemoTrip(
      this.destination, this.start, this.end, this.budgetMinor, this.expenses);

  final String destination;
  final DateTime start;
  final DateTime end;
  final int budgetMinor;
  final List<DemoExpense> expenses;
}

/// Fictional sample data for a coherent December 2026 scenario in TND.
///
/// It is written only into the separate demo database
/// ([AppDatabase.demo]); the user's own database is never touched.
class DemoData {
  DemoData._();

  static const profileName = 'Sami Trabelsi';
  static const profileEmail = 'sami.demo@example.com';

  static const eurRate = 3.40;
  static const usdRate = 3.12;

  /// Monthly budgets in TND millimes.
  static final budgets = {
    DateTime(2026, 11): 2400000,
    DateTime(2026, 12): 2500000,
  };

  static final novemberExpenses = [
    DemoExpense(
        'Rent – November', 'Rent / Housing', 750000, DateTime(2026, 11, 1)),
    DemoExpense(
        'Supermarket groceries', 'Groceries', 118400, DateTime(2026, 11, 3)),
    DemoExpense('Electricity & water', 'Bills & Utilities', 71300,
        DateTime(2026, 11, 5)),
    DemoExpense(
        'Internet – fiber', 'Bills & Utilities', 79000, DateTime(2026, 11, 7)),
    DemoExpense('Fuel', 'Transport', 65000, DateTime(2026, 11, 9)),
    DemoExpense('Weekly market', 'Groceries', 62750, DateTime(2026, 11, 12)),
    DemoExpense('Football match tickets', 'Entertainment', 40000,
        DateTime(2026, 11, 15)),
    DemoExpense('Running shoes', 'Shopping', 219000, DateTime(2026, 11, 18)),
    DemoExpense('Pharmacy', 'Health', 31800, DateTime(2026, 11, 20)),
    DemoExpense(
        'Supermarket groceries', 'Groceries', 104200, DateTime(2026, 11, 24)),
    DemoExpense(
        'Dinner with friends', 'Food & Dining', 58500, DateTime(2026, 11, 27)),
    DemoExpense('Metro & bus pass', 'Transport', 30000, DateTime(2026, 11, 30)),
  ];

  static final decemberExpenses = [
    DemoExpense(
        'Rent – December', 'Rent / Housing', 750000, DateTime(2026, 12, 1)),
    DemoExpense(
        'Supermarket groceries', 'Groceries', 86450, DateTime(2026, 12, 2)),
    DemoExpense('Electricity & water', 'Bills & Utilities', 64200,
        DateTime(2026, 12, 3)),
    DemoExpense('Metro & bus pass', 'Transport', 30000, DateTime(2026, 12, 3)),
    DemoExpense(
        'Lunch with colleagues', 'Food & Dining', 42500, DateTime(2026, 12, 4)),
    DemoExpense(
        'Pharmacy – cold medicine', 'Health', 23750, DateTime(2026, 12, 5)),
    DemoExpense('Fuel', 'Transport', 70000, DateTime(2026, 12, 6)),
    DemoExpense(
        'Cinema tickets', 'Entertainment', 28000, DateTime(2026, 12, 6)),
    DemoExpense(
        'Internet – fiber', 'Bills & Utilities', 79000, DateTime(2026, 12, 7)),
    DemoExpense('Winter jacket', 'Shopping', 189900, DateTime(2026, 12, 8)),
    DemoExpense('Weekly market', 'Groceries', 54300, DateTime(2026, 12, 9)),
    DemoExpense(
        'Coffee & pastries', 'Food & Dining', 12800, DateTime(2026, 12, 10)),
    DemoExpense('Music streaming', 'Subscriptions', 499, DateTime(2026, 12, 10),
        currency: 'EUR'),
    DemoExpense('Dentist check-up', 'Health', 80000, DateTime(2026, 12, 11)),
    DemoExpense(
        'Online design course', 'Education', 120000, DateTime(2026, 12, 12)),
    DemoExpense('Taxi to the train station', 'Transport', 25000,
        DateTime(2026, 12, 13)),
    DemoExpense(
        'Birthday gift for my sister', 'Family', 95000, DateTime(2026, 12, 13)),
    DemoExpense('Haircut', 'Personal Care', 20000, DateTime(2026, 12, 14)),
    DemoExpense(
        'Supermarket groceries', 'Groceries', 97650, DateTime(2026, 12, 15)),
    DemoExpense('Family dinner at the seafood restaurant by the harbour',
        'Food & Dining', 135000, DateTime(2026, 12, 15)),
    DemoExpense(
        'Mobile top-up', 'Bills & Utilities', 20000, DateTime(2026, 12, 16)),
  ];

  static final specialPurchases = [
    DemoGoal('Laptop for work', 4200000, DateTime(2026, 9, 2), [
      (DateTime(2026, 9, 5), 600000),
      (DateTime(2026, 10, 5), 800000),
      (DateTime(2026, 11, 5), 750000),
      (DateTime(2026, 12, 5), 500000),
    ]),
    DemoGoal('Washing machine', 1450000, DateTime(2026, 10, 1), [
      (DateTime(2026, 10, 3), 700000),
      (DateTime(2026, 11, 4), 750000),
    ]),
    DemoGoal(
        'Noise-cancelling headphones',
        29900,
        DateTime(2026, 11, 10),
        [
          (DateTime(2026, 11, 12), 7000),
          (DateTime(2026, 12, 9), 5000),
        ],
        currency: 'EUR'),
    DemoGoal('New smartphone', 2300000, DateTime(2026, 12, 1), [
      (DateTime(2026, 12, 2), 300000),
    ]),
  ];

  static final savingsGoals = [
    DemoGoal('Emergency fund', 10000000, DateTime(2026, 1, 1), [
      for (var month = 1; month <= 12; month++)
        (DateTime(2026, month, 1), month == 1 ? 1800000 : 400000),
    ]),
    DemoGoal('Car down payment', 15000000, DateTime(2026, 4, 1), [
      (DateTime(2026, 4, 1), 1500000),
      (DateTime(2026, 7, 1), 1250000),
      (DateTime(2026, 10, 1), 1000000),
    ]),
    DemoGoal('Summer holiday 2027', 3000000, DateTime(2026, 6, 1), [
      (DateTime(2026, 6, 1), 600000),
      (DateTime(2026, 8, 1), 500000),
      (DateTime(2026, 10, 1), 500000),
      (DateTime(2026, 12, 1), 500000),
    ]),
  ];

  static final trips = [
    DemoTrip(
        'Tozeur & Douz', DateTime(2026, 11, 6), DateTime(2026, 11, 9), 900000, [
      DemoExpense(
          'Desert hotel – 3 nights', 'Hotel', 420000, DateTime(2026, 11, 6)),
      DemoExpense('Train tickets', 'Tickets', 64000, DateTime(2026, 11, 6)),
      DemoExpense('Meals', 'Food', 135000, DateTime(2026, 11, 8)),
      DemoExpense('Quad tour in the dunes', 'Activities', 180000,
          DateTime(2026, 11, 7)),
    ]),
    DemoTrip('Hammamet & Nabeul', DateTime(2026, 12, 14),
        DateTime(2026, 12, 19), 1100000, [
      DemoExpense('Seaside hotel', 'Hotel', 480000, DateTime(2026, 12, 14)),
      DemoExpense(
          'Louage there and back', 'Transport', 35000, DateTime(2026, 12, 14)),
      DemoExpense('Restaurants', 'Food', 96500, DateTime(2026, 12, 15)),
      DemoExpense(
          'Pottery workshop', 'Activities', 60000, DateTime(2026, 12, 15)),
    ]),
    DemoTrip(
        'Istanbul', DateTime(2027, 2, 12), DateTime(2027, 2, 17), 4500000, [
      DemoExpense('Return flights', 'Tickets', 1380000, DateTime(2027, 2, 12)),
      DemoExpense('Hotel deposit', 'Hotel', 42000, DateTime(2027, 2, 12),
          currency: 'EUR'),
    ]),
  ];
}

/// Seeds, checks and resets the demo database.
class DemoDataService {
  DemoDataService(this.database);

  final AppDatabase database;

  static const _seededKey = 'demo_seeded';
  static const _version = '1';

  void _checkDemo() {
    if (!database.isDemo) {
      throw StateError('Demo data may only be written to the demo database.');
    }
  }

  Future<bool> isSeeded() async =>
      await database.getSetting(_seededKey) == _version;

  /// Seeds once; later calls change nothing, so restarts never duplicate
  /// records. [profileId] is the signed-in user's id, so the session finds
  /// the demo profile.
  Future<void> ensureSeeded({int? profileId}) async {
    _checkDemo();
    if (!await isSeeded()) await _seed();
    if (profileId != null) await _ensureProfile(profileId);
  }

  /// Replaces everything in the demo database with fresh sample data.
  Future<void> reset({int? profileId}) async {
    _checkDemo();
    await database.transaction(() async {
      await database.delete(database.contributions).go();
      await database.delete(database.budgetTransactions).go();
      await database.delete(database.trips).go();
      await database.delete(database.budgets).go();
      await database.delete(database.recurringRules).go();
      await database.delete(database.exchangeRates).go();
      await database.delete(database.debts).go();
      await database.delete(database.appSettings).go();
      await database.delete(database.userProfiles).go();
    });
    await ensureSeeded(profileId: profileId);
  }

  Future<void> _ensureProfile(int id) async {
    final existing = await (database.select(database.userProfiles)
          ..where((p) => p.id.equals(id)))
        .getSingleOrNull();
    if (existing != null) return;
    await database.into(database.userProfiles).insert(
          UserProfilesCompanion.insert(
            id: Value(id),
            name: DemoData.profileName,
            email: DemoData.profileEmail,
            createdAt: DateTime(2026, 1, 1),
          ),
        );
  }

  Future<void> _seed() async {
    await database.seedCategories();
    final repository = BudgetRepository(database);
    await database.transaction(() async {
      await repository.setExchangeRate(currency: 'EUR', rate: DemoData.eurRate);
      await repository.setExchangeRate(currency: 'USD', rate: DemoData.usdRate);

      for (final entry in DemoData.budgets.entries) {
        await repository.setMonthlyBudget(
            amountMinor: entry.value, period: entry.key);
      }
      for (final expense in [
        ...DemoData.novemberExpenses,
        ...DemoData.decemberExpenses,
      ]) {
        await repository.addMonthlyExpense(
          title: expense.title,
          subcategory: expense.subcategory,
          amountMinor: expense.amountMinor,
          currency: expense.currency,
          date: expense.date,
        );
      }

      for (final trip in DemoData.trips) {
        await repository.addTrip(
          destination: trip.destination,
          startDate: trip.start,
          endDate: trip.end,
          budgetMinor: trip.budgetMinor,
        );
        final tripId = (await (database.select(database.trips)
                  ..orderBy([(t) => OrderingTerm.desc(t.id)])
                  ..limit(1))
                .getSingle())
            .id;
        for (final expense in trip.expenses) {
          await repository.addTravelExpense(
            tripId: tripId,
            title: expense.title,
            subcategory: expense.subcategory,
            amountMinor: expense.amountMinor,
            currency: expense.currency,
            date: expense.date,
          );
        }
      }

      for (final goal in DemoData.specialPurchases) {
        await _insertGoal('special', goal);
      }
      int? emergencyFundId;
      for (final goal in DemoData.savingsGoals) {
        final id = await _insertGoal('savings', goal);
        emergencyFundId ??= id;
      }

      await repository.addRecurringRule(
        title: 'Rent',
        categoryType: 'monthly',
        subcategory: 'Rent / Housing',
        amountMinor: 750000,
        currency: 'TND',
        frequency: 'monthly',
        nextDueDate: DateTime(2027, 1, 1),
      );
      await repository.addRecurringRule(
        title: 'Internet – fiber',
        categoryType: 'monthly',
        subcategory: 'Bills & Utilities',
        amountMinor: 79000,
        currency: 'TND',
        frequency: 'monthly',
        nextDueDate: DateTime(2027, 1, 7),
      );
      await repository.addRecurringRule(
        title: 'Auto-save: Emergency fund',
        categoryType: 'savings',
        subcategory: '',
        amountMinor: 400000,
        currency: 'TND',
        frequency: 'monthly',
        nextDueDate: DateTime(2027, 1, 1),
        savingsGoalId: emergencyFundId,
      );

      await database.setSetting(_seededKey, _version);
    });
  }

  /// Inserts a goal with its saving log; the funded total in the goal's
  /// notes always equals the sum of its contributions.
  Future<int> _insertGoal(String type, DemoGoal goal) async {
    final category = await (database.select(database.categories)
          ..where((c) => c.type.equals(type))
          ..orderBy([(c) => OrderingTerm.asc(c.id)])
          ..limit(1))
        .getSingle();
    final rate = goal.currency == 'TND'
        ? 1.0
        : goal.currency == 'EUR'
            ? DemoData.eurRate
            : DemoData.usdRate;
    final funded = goal.fundedMinor.clamp(0, goal.targetMinor).toInt();
    final id = await database.into(database.budgetTransactions).insert(
          BudgetTransactionsCompanion.insert(
            categoryId: category.id,
            title: goal.title,
            amountMinor: goal.targetMinor,
            currency: Value(goal.currency),
            convertedAmountMinor:
                convertToTndMinor(goal.targetMinor, goal.currency, rate),
            exchangeRate: Value(rate),
            date: goal.created,
            isPurchased: Value(funded == goal.targetMinor),
            notes: Value(writeFundedAmount(funded)),
          ),
        );
    for (final (date, amount) in goal.contributions) {
      await database.into(database.contributions).insert(
            ContributionsCompanion.insert(
              goalId: id,
              amountMinor: amount,
              convertedAmountMinor:
                  convertToTndMinor(amount, goal.currency, rate),
              date: date,
            ),
          );
    }
    return id;
  }
}
