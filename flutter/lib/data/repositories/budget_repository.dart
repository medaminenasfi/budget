import 'package:drift/drift.dart';

import '../local/database.dart';

/// Funded amount of a savings goal / special purchase, stored as `saved:N`
/// (goal-currency minor units) in the item's notes.
int fundedAmount(String? notes,
    {required int targetMinor, required bool completed}) {
  final match = RegExp(r'saved:(\d+)').firstMatch(notes ?? '');
  if (match != null) {
    final saved = int.tryParse(match.group(1)!) ?? 0;
    return saved.clamp(0, targetMinor).toInt();
  }
  return completed ? targetMinor : 0;
}

String writeFundedAmount(int savedMinor) => 'saved:$savedMinor';

/// Converts an amount in [currency] minor units into TND millimes.
/// [rate] is "1 unit of currency = rate TND". Non-TND currencies use cents.
int convertToTndMinor(int amountMinor, String currency, double rate) {
  if (currency == 'TND') return amountMinor;
  return (amountMinor * rate * 10).round();
}

/// Inverse of [convertToTndMinor]: TND millimes into [currency] minor units.
int convertFromTndMinor(int tndMinor, String currency, double rate) {
  if (currency == 'TND') return tndMinor;
  if (rate <= 0) return 0;
  return (tndMinor / rate / 10).round();
}

/// Week-of-month bucket (0-based) for the weekly bar chart: days 1-7 → 0,
/// 8-14 → 1, 15-21 → 2, 22-28 → 3, 29+ → 4.
int weekOfMonthIndex(DateTime date) => ((date.day - 1) ~/ 7).clamp(0, 4);

/// Dates in [period]'s calendar month: from the 1st at 00:00 up to, but not
/// including, the 1st of the next month (BETWEEN would count that instant in
/// both months).
Expression<bool> _inMonth(GeneratedColumn<DateTime> date, DateTime period) =>
    date.isBiggerOrEqualValue(DateTime(period.year, period.month)) &
    date.isSmallerThanValue(DateTime(period.year, period.month + 1));

class CategorySummary {
  const CategorySummary({
    required this.category,
    required this.budgetMinor,
    required this.spentMinor,
  });

  final Category category;
  final int? budgetMinor;
  final int spentMinor;

  int get remainingMinor => (budgetMinor ?? 0) - spentMinor;
}

class TrendPoint {
  const TrendPoint({required this.month, required this.totals});

  final DateTime month;
  final Map<String, int> totals;
}

/// A spending budget that reached the warning threshold.
///
/// [key] identifies the budget for de-duplicating notifications
/// (`monthly:2026-12` or `trip:5`). [tripName] is null for the monthly budget.
class BudgetAlert {
  const BudgetAlert({
    required this.key,
    required this.percentUsed,
    this.tripName,
  });

  final String key;
  final int percentUsed;
  final String? tripName;

  bool get isMonthly => tripName == null;
}

class TripProgress {
  const TripProgress({
    required this.trip,
    required this.budgetMinor,
    required this.spentMinor,
  });

  final Trip trip;
  final int budgetMinor;
  final int spentMinor;

  int get remainingMinor => budgetMinor - spentMinor;
}

class BudgetRepository {
  BudgetRepository(this.database);

  final AppDatabase database;

  // ---------------------------------------------------------------------------
  // Dashboard
  // ---------------------------------------------------------------------------

  Future<List<CategorySummary>> dashboardSummaries(DateTime period) async {
    final categoryRows = await (database.select(database.categories)
          ..orderBy([(category) => OrderingTerm.asc(category.id)]))
        .get();
    final allCategories = <Category>[];
    final seenTypes = <String>{};
    for (final category in categoryRows) {
      if (seenTypes.add(category.type)) allCategories.add(category);
    }
    final summaries = <CategorySummary>[];

    for (final category in allCategories) {
      if (category.type == 'debt') continue; // shown as the debt badge
      if (category.type == 'special' || category.type == 'savings') {
        final items = await (database.select(database.budgetTransactions)
              ..where((t) => t.categoryId.equals(category.id)))
            .get();
        var target = 0;
        var funded = 0;
        for (final item in items) {
          target += item.convertedAmountMinor;
          final savedOrig = fundedAmount(
            item.notes,
            targetMinor: item.amountMinor,
            completed: item.isPurchased,
          );
          funded += convertToTndMinor(
            savedOrig,
            item.currency,
            item.exchangeRate,
          );
        }
        summaries.add(CategorySummary(
          category: category,
          budgetMinor: target == 0 ? null : target,
          spentMinor: funded,
        ));
        continue;
      }

      final budgetRows = await (database.select(database.budgets)
            ..where((budget) =>
                budget.categoryId.equals(category.id) &
                budget.periodMonth.equals(period.month) &
                budget.periodYear.equals(period.year)))
          .get();
      final transactions = await (database.select(database.budgetTransactions)
            ..where(
              (transaction) =>
                  transaction.categoryId.equals(category.id) &
                  _inMonth(transaction.date, period),
            ))
          .get();
      summaries.add(CategorySummary(
        category: category,
        budgetMinor: budgetRows.isEmpty
            ? null
            : budgetRows.fold<int>(
                0,
                (total, budget) => total + budget.amountMinor,
              ),
        spentMinor: transactions.fold(0,
            (total, transaction) => total + transaction.convertedAmountMinor),
      ));
    }
    return summaries;
  }

  /// Spending budgets at or above [warnPercent]: this month's Monthly
  /// Expenses budget and every trip budget.
  Future<List<BudgetAlert>> budgetAlerts(DateTime period,
      {int warnPercent = 80}) async {
    final alerts = <BudgetAlert>[];
    final monthly = await _category('monthly');
    final budgetRows = await (database.select(database.budgets)
          ..where((budget) =>
              budget.categoryId.equals(monthly.id) &
              budget.periodMonth.equals(period.month) &
              budget.periodYear.equals(period.year)))
        .get();
    final monthlyBudget =
        budgetRows.fold<int>(0, (total, budget) => total + budget.amountMinor);
    if (monthlyBudget > 0) {
      final spent = (await _monthlyExpenses(period))
          .fold<int>(0, (sum, item) => sum + item.convertedAmountMinor);
      final percent = (spent * 100 / monthlyBudget).round();
      if (percent >= warnPercent) {
        alerts.add(BudgetAlert(
          key: 'monthly:${period.year}-${period.month}',
          percentUsed: percent,
        ));
      }
    }
    final today = DateTime(period.year, period.month, period.day);
    for (final trip in await tripsWithProgress()) {
      if (trip.budgetMinor <= 0) continue;
      // A finished trip's budget can no longer be acted on: no alert.
      if (trip.trip.endDate.isBefore(today)) continue;
      final percent = (trip.spentMinor * 100 / trip.budgetMinor).round();
      if (percent >= warnPercent) {
        alerts.add(BudgetAlert(
          key: 'trip:${trip.trip.id}',
          percentUsed: percent,
          tripName: trip.trip.destination,
        ));
      }
    }
    return alerts;
  }

  Future<List<TrendPoint>> sixMonthTrend(DateTime endMonth) async {
    final categories = await database.select(database.categories).get();
    final startMonth = DateTime(endMonth.year, endMonth.month - 5);
    final end = DateTime(endMonth.year, endMonth.month + 1);
    final transactions = await (database.select(database.budgetTransactions)
          ..where((transaction) =>
              transaction.date.isBetweenValues(startMonth, end)))
        .get();
    final savingsLog = await (database.select(database.contributions)
          ..where((item) => item.date.isBetweenValues(startMonth, end)))
        .get();
    final typeById = {for (final c in categories) c.id: c.type};
    final goalTypes = <int, String>{};
    if (savingsLog.isNotEmpty) {
      final goals = await (database.select(database.budgetTransactions)
            ..where((item) =>
                item.id.isIn(savingsLog.map((entry) => entry.goalId).toSet())))
          .get();
      for (final goal in goals) {
        goalTypes[goal.id] = typeById[goal.categoryId] ?? '';
      }
    }

    final points = <TrendPoint>[];
    for (var offset = 0; offset < 6; offset++) {
      final month = DateTime(startMonth.year, startMonth.month + offset);
      bool inMonth(DateTime date) =>
          date.year == month.year && date.month == month.month;
      final totals = <String, int>{
        'monthly': 0,
        'special': 0,
        'travel': 0,
        'savings': 0,
      };
      for (final transaction in transactions) {
        final type = typeById[transaction.categoryId];
        if (!inMonth(transaction.date)) continue;
        if (type == 'monthly' || type == 'travel') {
          totals[type!] = totals[type]! + transaction.convertedAmountMinor;
        }
      }
      // Savings and special purchases trend by money actually put in.
      for (final entry in savingsLog) {
        final type = goalTypes[entry.goalId];
        if (!inMonth(entry.date)) continue;
        if (type == 'savings' || type == 'special') {
          totals[type!] = totals[type]! + entry.convertedAmountMinor;
        }
      }
      points.add(TrendPoint(month: month, totals: totals));
    }
    return points;
  }

  // ---------------------------------------------------------------------------
  // Monthly expenses
  // ---------------------------------------------------------------------------

  Future<List<BudgetTransaction>> monthlyExpenses(DateTime period) {
    return _monthlyExpenses(period);
  }

  Future<List<BudgetTransaction>> _monthlyExpenses(DateTime period) async {
    final category = await _category('monthly');
    return (database.select(database.budgetTransactions)
          ..where((transaction) =>
              transaction.categoryId.equals(category.id) &
              _inMonth(transaction.date, period))
          ..orderBy([(transaction) => OrderingTerm.desc(transaction.date)]))
        .get();
  }

  Future<void> setMonthlyBudget(
      {required int amountMinor, required DateTime period}) async {
    await setCategoryBudget(
      type: 'monthly',
      amountMinor: amountMinor,
      period: period,
    );
  }

  Future<void> setCategoryBudget({
    required String type,
    required int amountMinor,
    required DateTime period,
  }) async {
    final category = await _category(type);
    final existingRows = await (database.select(database.budgets)
          ..where((budget) =>
              budget.categoryId.equals(category.id) &
              budget.periodMonth.equals(period.month) &
              budget.periodYear.equals(period.year) &
              budget.scopeId.equals(0))
          ..orderBy([(budget) => OrderingTerm.asc(budget.id)]))
        .get();
    final existing = existingRows.isEmpty ? null : existingRows.first;

    if (existing == null) {
      await database.into(database.budgets).insert(
            BudgetsCompanion.insert(
              categoryId: category.id,
              amountMinor: amountMinor,
              periodMonth: period.month,
              periodYear: period.year,
              periodStart: DateTime(period.year, period.month),
              scopeId: const Value(0),
            ),
          );
    } else {
      await (database.update(database.budgets)
            ..where((budget) => budget.id.equals(existing.id)))
          .write(
        BudgetsCompanion(
          amountMinor: Value(amountMinor),
          periodStart: Value(DateTime(period.year, period.month)),
        ),
      );
    }
  }

  /// The monthly budget (TND millimes) for [period], or null when unset.
  Future<int?> monthlyBudget(DateTime period) async {
    final category = await _category('monthly');
    final rows = await (database.select(database.budgets)
          ..where((budget) =>
              budget.categoryId.equals(category.id) &
              budget.periodMonth.equals(period.month) &
              budget.periodYear.equals(period.year)))
        .get();
    if (rows.isEmpty) return null;
    return rows.fold<int>(0, (total, budget) => total + budget.amountMinor);
  }

  Future<void> addMonthlyExpense({
    required String title,
    required String subcategory,
    required int amountMinor,
    required String currency,
    required DateTime date,
    String? receiptPhotoPath,
  }) async {
    final category = await _category('monthly');
    final rate = await exchangeRate(currency);
    await database.into(database.budgetTransactions).insert(
          BudgetTransactionsCompanion.insert(
            categoryId: category.id,
            title: title,
            subcategory: Value(subcategory.isEmpty ? null : subcategory),
            amountMinor: amountMinor,
            currency: Value(currency),
            convertedAmountMinor:
                convertToTndMinor(amountMinor, currency, rate),
            exchangeRate: Value(rate),
            date: date,
            receiptPhotoPath: Value(receiptPhotoPath),
          ),
        );
  }

  Future<void> updateMonthlyExpense({
    required int id,
    required String title,
    required String subcategory,
    required int amountMinor,
    required String currency,
    required DateTime date,
    String? receiptPhotoPath,
  }) async {
    final rate = await exchangeRate(currency);
    await (database.update(database.budgetTransactions)
          ..where((transaction) => transaction.id.equals(id)))
        .write(
      BudgetTransactionsCompanion(
        title: Value(title),
        subcategory: Value(subcategory.isEmpty ? null : subcategory),
        amountMinor: Value(amountMinor),
        currency: Value(currency),
        convertedAmountMinor:
            Value(convertToTndMinor(amountMinor, currency, rate)),
        exchangeRate: Value(rate),
        date: Value(date),
        receiptPhotoPath: Value(receiptPhotoPath),
      ),
    );
  }

  Future<void> deleteExpense(int id) {
    return (database.delete(database.budgetTransactions)
          ..where((transaction) => transaction.id.equals(id)))
        .go();
  }

  Future<Category> _category(String type) async {
    final rows = await (database.select(database.categories)
          ..where((category) => category.type.equals(type))
          ..orderBy([(category) => OrderingTerm.asc(category.id)])
          ..limit(1))
        .get();
    if (rows.isEmpty) throw StateError('Category not found: $type');
    return rows.first;
  }

  // ---------------------------------------------------------------------------
  // Special purchases
  // ---------------------------------------------------------------------------

  Future<List<BudgetTransaction>> specialPurchases() async {
    final category = await _category('special');
    return (database.select(database.budgetTransactions)
          ..where((item) => item.categoryId.equals(category.id))
          ..orderBy([(item) => OrderingTerm.desc(item.date)]))
        .get();
  }

  Future<void> addSpecialPurchase({
    required String title,
    required int amountMinor,
    required String currency,
    String? receiptPhotoPath,
  }) async {
    final category = await _category('special');
    final rate = await exchangeRate(currency);
    await database.into(database.budgetTransactions).insert(
          BudgetTransactionsCompanion.insert(
            categoryId: category.id,
            title: title,
            amountMinor: amountMinor,
            currency: Value(currency),
            convertedAmountMinor:
                convertToTndMinor(amountMinor, currency, rate),
            exchangeRate: Value(rate),
            isPurchased: const Value(false),
            notes: Value(writeFundedAmount(0)),
            date: DateTime.now(),
            receiptPhotoPath: Value(receiptPhotoPath),
          ),
        );
  }

  Future<void> contributeToSpecialPurchase({
    required BudgetTransaction item,
    required int addMinor,
  }) =>
      _contribute(item: item, addMinor: addMinor);

  /// Marks a wishlist item as bought (fully funded) or back to not bought.
  Future<void> setPurchased(BudgetTransaction item, bool purchased) async {
    if (purchased) {
      final already = fundedAmount(
        item.notes,
        targetMinor: item.amountMinor,
        completed: item.isPurchased,
      );
      final missing = item.amountMinor - already;
      if (missing > 0) {
        await _contribute(item: item, addMinor: missing);
      }
    }
    await (database.update(database.budgetTransactions)
          ..where((transaction) => transaction.id.equals(item.id)))
        .write(BudgetTransactionsCompanion(isPurchased: Value(purchased)));
  }

  Future<void> updateSpecialPurchase({
    required int id,
    required String title,
    required int amountMinor,
    required String currency,
    String? receiptPhotoPath,
  }) =>
      _updateGoal(
        id: id,
        title: title,
        amountMinor: amountMinor,
        currency: currency,
        receiptPhotoPath: Value(receiptPhotoPath),
      );

  Future<void> deleteSpecialPurchase(int id) => _deleteGoal(id);

  // ---------------------------------------------------------------------------
  // Travel
  // ---------------------------------------------------------------------------

  Future<List<Trip>> trips() {
    return (database.select(database.trips)
          ..orderBy([(trip) => OrderingTerm.desc(trip.startDate)]))
        .get();
  }

  Future<List<TripProgress>> tripsWithProgress() async {
    final allTrips = await trips();
    final result = <TripProgress>[];
    for (final trip in allTrips) {
      final budgetRows = await (database.select(database.budgets)
            ..where((budget) => budget.id.equals(trip.budgetId))
            ..limit(1))
          .get();
      final expenses = await travelExpenses(trip.id);
      final spent =
          expenses.fold<int>(0, (sum, item) => sum + item.convertedAmountMinor);
      result.add(TripProgress(
        trip: trip,
        budgetMinor: budgetRows.isEmpty ? 0 : budgetRows.first.amountMinor,
        spentMinor: spent,
      ));
    }
    return result;
  }

  Future<void> addTrip({
    required String destination,
    required DateTime startDate,
    required DateTime endDate,
    required int budgetMinor,
  }) async {
    final category = await _category('travel');
    final budgetId = await database.into(database.budgets).insert(
          BudgetsCompanion.insert(
            categoryId: category.id,
            amountMinor: budgetMinor,
            periodMonth: startDate.month,
            periodYear: startDate.year,
            periodStart: startDate,
            periodEnd: Value(endDate),
            scopeId: Value(await _freeTripScope(category.id, startDate)),
          ),
        );
    await database.into(database.trips).insert(
          TripsCompanion.insert(
            destination: destination,
            startDate: startDate,
            endDate: endDate,
            budgetId: budgetId,
          ),
        );
  }

  /// A budget scope for a new trip that no other budget of the same month
  /// uses. Trips starting on the same day would otherwise collide on the
  /// unique (category, month, year, scope) index.
  Future<int> _freeTripScope(int categoryId, DateTime startDate) async {
    var scope = startDate.microsecondsSinceEpoch;
    if (scope == 0) scope = 1; // 0 is the category-wide budget
    final taken = (await (database.select(database.budgets)
              ..where((budget) =>
                  budget.categoryId.equals(categoryId) &
                  budget.periodMonth.equals(startDate.month) &
                  budget.periodYear.equals(startDate.year)))
            .get())
        .map((budget) => budget.scopeId)
        .toSet();
    while (taken.contains(scope)) {
      scope++;
    }
    return scope;
  }

  Future<List<BudgetTransaction>> travelExpenses(int tripId) {
    return (database.select(database.budgetTransactions)
          ..where((item) => item.tripId.equals(tripId))
          ..orderBy([(item) => OrderingTerm.desc(item.date)]))
        .get();
  }

  Future<void> addTravelExpense({
    required int tripId,
    required String title,
    required String subcategory,
    required int amountMinor,
    required String currency,
    DateTime? date,
    String? receiptPhotoPath,
  }) async {
    final category = await _category('travel');
    final rate = await exchangeRate(currency);
    await database.into(database.budgetTransactions).insert(
          BudgetTransactionsCompanion.insert(
            categoryId: category.id,
            tripId: Value(tripId),
            title: title,
            subcategory: Value(subcategory.isEmpty ? null : subcategory),
            amountMinor: amountMinor,
            currency: Value(currency),
            convertedAmountMinor:
                convertToTndMinor(amountMinor, currency, rate),
            exchangeRate: Value(rate),
            date: date ?? DateTime.now(),
            receiptPhotoPath: Value(receiptPhotoPath),
          ),
        );
  }

  Future<void> updateTravelExpense({
    required int id,
    required String title,
    required String subcategory,
    required int amountMinor,
    required String currency,
    DateTime? date,
    String? receiptPhotoPath,
  }) async {
    final rate = await exchangeRate(currency);
    await (database.update(database.budgetTransactions)
          ..where((item) => item.id.equals(id)))
        .write(
      BudgetTransactionsCompanion(
        title: Value(title),
        subcategory: Value(subcategory.isEmpty ? null : subcategory),
        amountMinor: Value(amountMinor),
        currency: Value(currency),
        convertedAmountMinor:
            Value(convertToTndMinor(amountMinor, currency, rate)),
        exchangeRate: Value(rate),
        date: date == null ? const Value.absent() : Value(date),
        receiptPhotoPath: Value(receiptPhotoPath),
      ),
    );
  }

  Future<void> deleteTravelExpense(int id) {
    return (database.delete(database.budgetTransactions)
          ..where((item) => item.id.equals(id)))
        .go();
  }

  Future<void> deleteTrip(Trip trip) async {
    await (database.delete(database.budgetTransactions)
          ..where((item) => item.tripId.equals(trip.id)))
        .go();
    await (database.delete(database.trips)
          ..where((item) => item.id.equals(trip.id)))
        .go();
    await (database.delete(database.budgets)
          ..where((item) => item.id.equals(trip.budgetId)))
        .go();
  }

  Future<void> updateTrip({
    required Trip trip,
    required String destination,
    required DateTime startDate,
    required DateTime endDate,
    required int budgetMinor,
  }) async {
    await (database.update(database.trips)
          ..where((item) => item.id.equals(trip.id)))
        .write(
      TripsCompanion(
        destination: Value(destination),
        startDate: Value(startDate),
        endDate: Value(endDate),
      ),
    );
    await (database.update(database.budgets)
          ..where((item) => item.id.equals(trip.budgetId)))
        .write(
      BudgetsCompanion(
        amountMinor: Value(budgetMinor),
        periodMonth: Value(startDate.month),
        periodYear: Value(startDate.year),
        periodStart: Value(startDate),
        periodEnd: Value(endDate),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Savings
  // ---------------------------------------------------------------------------

  Future<CategorySummary> savingsSummary() async {
    final category = await _category('savings');
    final records = await (database.select(database.budgetTransactions)
          ..where((item) => item.categoryId.equals(category.id)))
        .get();
    var target = 0;
    var funded = 0;
    for (final item in records) {
      target += item.convertedAmountMinor;
      final savedOrig = fundedAmount(
        item.notes,
        targetMinor: item.amountMinor,
        completed: item.isPurchased,
      );
      funded += convertToTndMinor(savedOrig, item.currency, item.exchangeRate);
    }
    return CategorySummary(
      category: category,
      budgetMinor: target == 0 ? null : target,
      spentMinor: funded,
    );
  }

  Future<List<BudgetTransaction>> savingsRecords() async {
    final category = await _category('savings');
    return (database.select(database.budgetTransactions)
          ..where((item) => item.categoryId.equals(category.id))
          ..orderBy([(item) => OrderingTerm.desc(item.date)]))
        .get();
  }

  Future<void> addSavingGoal({
    required String title,
    required int amountMinor,
    required String currency,
  }) async {
    final category = await _category('savings');
    final rate = await exchangeRate(currency);
    await database.into(database.budgetTransactions).insert(
          BudgetTransactionsCompanion.insert(
            categoryId: category.id,
            title: title,
            amountMinor: amountMinor,
            currency: Value(currency),
            convertedAmountMinor:
                convertToTndMinor(amountMinor, currency, rate),
            exchangeRate: Value(rate),
            notes: Value(writeFundedAmount(0)),
            date: DateTime.now(),
          ),
        );
  }

  Future<void> contributeToSaving({
    required BudgetTransaction item,
    required int addMinor,
  }) =>
      _contribute(item: item, addMinor: addMinor);

  Future<void> updateSaving({
    required int id,
    required String title,
    required int amountMinor,
    required String currency,
  }) =>
      _updateGoal(
        id: id,
        title: title,
        amountMinor: amountMinor,
        currency: currency,
      );

  Future<void> deleteSaving(int id) => _deleteGoal(id);

  /// The saving log of a goal or special purchase, newest first.
  Future<List<Contribution>> contributions(int goalId) {
    return (database.select(database.contributions)
          ..where((entry) => entry.goalId.equals(goalId))
          ..orderBy([(entry) => OrderingTerm.desc(entry.date)]))
        .get();
  }

  /// Adds money to a goal (savings goal or special purchase), logs it, and
  /// marks the goal complete once fully funded. Returns the amount added.
  Future<int> _contribute({
    required BudgetTransaction item,
    required int addMinor,
    int? recurringRuleId,
    DateTime? date,
  }) async {
    return database.transaction(() async {
      final fresh = await (database.select(database.budgetTransactions)
            ..where((transaction) => transaction.id.equals(item.id)))
          .getSingleOrNull();
      if (fresh == null) return 0;
      final already = fundedAmount(
        fresh.notes,
        targetMinor: fresh.amountMinor,
        completed: fresh.isPurchased,
      );
      final next = (already + addMinor).clamp(0, fresh.amountMinor).toInt();
      final added = next - already;
      await (database.update(database.budgetTransactions)
            ..where((transaction) => transaction.id.equals(fresh.id)))
          .write(
        BudgetTransactionsCompanion(
          notes: Value(writeFundedAmount(next)),
          isPurchased: Value(next == fresh.amountMinor),
        ),
      );
      if (added > 0) {
        await database.into(database.contributions).insert(
              ContributionsCompanion.insert(
                goalId: fresh.id,
                amountMinor: added,
                convertedAmountMinor: convertToTndMinor(
                    added, fresh.currency, fresh.exchangeRate),
                date: date ?? DateTime.now(),
                recurringRuleId: Value(recurringRuleId),
              ),
            );
      }
      return added;
    });
  }

  Future<void> _updateGoal({
    required int id,
    required String title,
    required int amountMinor,
    required String currency,
    Value<String?> receiptPhotoPath = const Value.absent(),
  }) async {
    final existing = await (database.select(database.budgetTransactions)
          ..where((item) => item.id.equals(id))
          ..limit(1))
        .getSingle();
    final funded = fundedAmount(
      existing.notes,
      targetMinor: amountMinor,
      completed: existing.isPurchased,
    );
    final rate = await exchangeRate(currency);
    await (database.update(database.budgetTransactions)
          ..where((item) => item.id.equals(id)))
        .write(
      BudgetTransactionsCompanion(
        title: Value(title),
        amountMinor: Value(amountMinor),
        currency: Value(currency),
        convertedAmountMinor:
            Value(convertToTndMinor(amountMinor, currency, rate)),
        exchangeRate: Value(rate),
        notes: Value(writeFundedAmount(funded)),
        isPurchased: Value(funded == amountMinor),
        receiptPhotoPath: receiptPhotoPath,
      ),
    );
  }

  Future<void> _deleteGoal(int id) async {
    await (database.delete(database.contributions)
          ..where((entry) => entry.goalId.equals(id)))
        .go();
    await (database.update(database.recurringRules)
          ..where((rule) => rule.savingsGoalId.equals(id)))
        .write(const RecurringRulesCompanion(active: Value(false)));
    await (database.delete(database.budgetTransactions)
          ..where((item) => item.id.equals(id)))
        .go();
  }

  // ---------------------------------------------------------------------------
  // Debts
  // ---------------------------------------------------------------------------

  Future<List<Debt>> debts({bool settled = false}) {
    return (database.select(database.debts)
          ..where((debt) => debt.settled.equals(settled))
          ..orderBy([(debt) => OrderingTerm.desc(debt.dateCreated)]))
        .get();
  }

  Future<void> addDebt({
    required String personName,
    required String direction,
    required int amountMinor,
    required String currency,
    DateTime? dueDate,
    String? notes,
  }) async {
    final rate = await exchangeRate(currency);
    await database.into(database.debts).insert(
          DebtsCompanion.insert(
            personName: personName,
            direction: direction,
            amountMinor: amountMinor,
            originalAmountMinor: Value(amountMinor),
            currency: Value(currency),
            convertedAmountMinor: convertToTndMinor(
              amountMinor,
              currency,
              rate,
            ),
            exchangeRate: Value(rate),
            dateCreated: DateTime.now(),
            dueDate: Value(dueDate),
            notes: Value(notes),
          ),
        );
  }

  /// Records a payment. When [recordAsExpenseTitle] is given and the debt is
  /// one I owe, the payment is also added to Monthly Expenses so it counts
  /// against this month's budget (spec §7).
  Future<void> payDebt({
    required Debt debt,
    required int payMinor,
    String? recordAsExpenseTitle,
  }) async {
    final paid = payMinor.clamp(0, debt.amountMinor).toInt();
    final remaining = debt.amountMinor - paid;
    if (remaining <= 0) {
      await (database.update(database.debts)
            ..where((d) => d.id.equals(debt.id)))
          .write(const DebtsCompanion(
        amountMinor: Value(0),
        convertedAmountMinor: Value(0),
        settled: Value(true),
      ));
    } else {
      final rate = await exchangeRate(debt.currency);
      await (database.update(database.debts)
            ..where((d) => d.id.equals(debt.id)))
          .write(
        DebtsCompanion(
          amountMinor: Value(remaining),
          convertedAmountMinor: Value(
            convertToTndMinor(remaining, debt.currency, rate),
          ),
        ),
      );
    }
    if (recordAsExpenseTitle != null && debt.direction == 'i_owe' && paid > 0) {
      await addMonthlyExpense(
        title: recordAsExpenseTitle,
        subcategory: 'Other',
        amountMinor: paid,
        currency: debt.currency,
        date: DateTime.now(),
      );
    }
  }

  Future<void> settleDebt(int id) async {
    await (database.update(database.debts)..where((debt) => debt.id.equals(id)))
        .write(const DebtsCompanion(
      amountMinor: Value(0),
      convertedAmountMinor: Value(0),
      settled: Value(true),
    ));
  }

  Future<void> deleteDebt(int id) {
    return (database.delete(database.debts)
          ..where((debt) => debt.id.equals(id)))
        .go();
  }

  // ---------------------------------------------------------------------------
  // Exchange rates
  // ---------------------------------------------------------------------------

  Future<List<ExchangeRate>> exchangeRates() {
    return database.select(database.exchangeRates).get();
  }

  /// "1 [currency] = rate TND". Falls back to 1 when no rate is stored.
  Future<double> exchangeRate(String currency) async {
    if (currency == 'TND') return 1;
    final rows = await (database.select(database.exchangeRates)
          ..where((rate) => rate.targetCurrency.equals(currency))
          ..orderBy([(rate) => OrderingTerm.desc(rate.updatedAt)])
          ..limit(1))
        .get();
    return rows.isEmpty ? 1 : rows.first.rate;
  }

  Future<void> setExchangeRate({
    required String currency,
    required double rate,
  }) async {
    final existing = await (database.select(database.exchangeRates)
          ..where((item) => item.targetCurrency.equals(currency))
          ..limit(1))
        .get();
    final companion = ExchangeRatesCompanion(
      baseCurrency: const Value('TND'),
      targetCurrency: Value(currency),
      rate: Value(rate),
      updatedAt: Value(DateTime.now()),
    );
    if (existing.isEmpty) {
      await database.into(database.exchangeRates).insert(companion);
    } else {
      await (database.update(database.exchangeRates)
            ..where((item) => item.id.equals(existing.first.id)))
          .write(companion);
    }
  }

  // ---------------------------------------------------------------------------
  // Recurring rules (subscriptions, rent, auto-save)
  // ---------------------------------------------------------------------------

  Future<List<RecurringRule>> recurringRules({bool activeOnly = true}) {
    final query = database.select(database.recurringRules);
    if (activeOnly) {
      query.where((rule) => rule.active.equals(true));
    }
    query.orderBy([(rule) => OrderingTerm.asc(rule.nextDueDate)]);
    return query.get();
  }

  Future<void> deleteRecurringRule(int id) {
    return (database.delete(database.recurringRules)
          ..where((rule) => rule.id.equals(id)))
        .go();
  }

  Future<void> setRecurringRuleActive(int id, bool active) async {
    await (database.update(database.recurringRules)
          ..where((rule) => rule.id.equals(id)))
        .write(RecurringRulesCompanion(active: Value(active)));
  }

  /// Adds a recurring rule. With [savingsGoalId] it is an auto-save rule that
  /// funds that goal; otherwise it inserts an expense of [categoryType].
  Future<void> addRecurringRule({
    required String title,
    required String categoryType,
    required String subcategory,
    required int amountMinor,
    required String currency,
    required String frequency,
    required DateTime nextDueDate,
    int? savingsGoalId,
  }) async {
    final category = await _category(categoryType);
    final rate = await exchangeRate(currency);
    await database.into(database.recurringRules).insert(
          RecurringRulesCompanion.insert(
            title: title,
            categoryId: category.id,
            subcategory: Value(subcategory.isEmpty ? null : subcategory),
            amountMinor: amountMinor,
            currency: Value(currency),
            exchangeRate: Value(rate),
            frequency: frequency,
            nextDueDate: nextDueDate,
            savingsGoalId: Value(savingsGoalId),
          ),
        );
  }

  /// App-open check (spec §7): for every active rule whose due date has
  /// passed, insert the expense (or fund the savings goal) for each missed
  /// occurrence, then advance the due date. Returns how many were applied.
  Future<int> processDueRecurringRules(DateTime now) async {
    final rules = await (database.select(database.recurringRules)
          ..where((rule) =>
              rule.active.equals(true) &
              rule.nextDueDate.isSmallerOrEqualValue(now)))
        .get();
    var applied = 0;
    for (final rule in rules) {
      var dueDate = rule.nextDueDate;
      while (!dueDate.isAfter(now)) {
        final occurrence = dueDate;
        final next = _advance(occurrence, rule.frequency);
        final didApply = rule.savingsGoalId != null
            ? await _applyAutoSave(rule, occurrence, next)
            : await _applyRecurringExpense(rule, occurrence, next);
        if (didApply) applied++;
        dueDate = next;
      }
    }
    return applied;
  }

  Future<bool> _applyRecurringExpense(
      RecurringRule rule, DateTime occurrence, DateTime next) {
    return database.transaction(() async {
      final existing = await (database.select(database.budgetTransactions)
            ..where((item) =>
                item.recurringRuleId.equals(rule.id) &
                item.date.equals(occurrence))
            ..limit(1))
          .get();
      if (existing.isEmpty) {
        await database.into(database.budgetTransactions).insert(
              BudgetTransactionsCompanion.insert(
                categoryId: rule.categoryId,
                title: rule.title,
                subcategory: Value(rule.subcategory),
                amountMinor: rule.amountMinor,
                currency: Value(rule.currency),
                convertedAmountMinor: convertToTndMinor(
                    rule.amountMinor, rule.currency, rule.exchangeRate),
                exchangeRate: Value(rule.exchangeRate),
                date: occurrence,
                isRecurring: const Value(true),
                recurringRuleId: Value(rule.id),
              ),
            );
      }
      await _advanceRule(rule.id, next);
      return existing.isEmpty;
    });
  }

  Future<bool> _applyAutoSave(
      RecurringRule rule, DateTime occurrence, DateTime next) async {
    final goal = await (database.select(database.budgetTransactions)
          ..where((item) => item.id.equals(rule.savingsGoalId!)))
        .getSingleOrNull();
    if (goal == null) {
      await setRecurringRuleActive(rule.id, false);
      await _advanceRule(rule.id, next);
      return false;
    }
    final already = await (database.select(database.contributions)
          ..where((entry) =>
              entry.recurringRuleId.equals(rule.id) &
              entry.date.equals(occurrence))
          ..limit(1))
        .get();
    var added = 0;
    if (already.isEmpty) {
      // Rule amount → TND → goal currency, using the locked-in rates.
      final inTnd =
          convertToTndMinor(rule.amountMinor, rule.currency, rule.exchangeRate);
      final inGoalCurrency =
          convertFromTndMinor(inTnd, goal.currency, goal.exchangeRate);
      added = await _contribute(
        item: goal,
        addMinor: inGoalCurrency,
        recurringRuleId: rule.id,
        date: occurrence,
      );
    }
    await _advanceRule(rule.id, next);
    return added > 0;
  }

  Future<void> _advanceRule(int ruleId, DateTime next) {
    return (database.update(database.recurringRules)
          ..where((item) => item.id.equals(ruleId)))
        .write(RecurringRulesCompanion(nextDueDate: Value(next)));
  }

  DateTime _advance(DateTime date, String frequency) {
    switch (frequency) {
      case 'weekly':
        return date.add(const Duration(days: 7));
      case 'yearly':
        return addMonthsClamped(date, 12);
      default:
        return addMonthsClamped(date, 1);
    }
  }
}

/// Adds [months] keeping the day inside the target month
/// (Jan 31 + 1 month → Feb 28/29, not Mar 3).
DateTime addMonthsClamped(DateTime date, int months) {
  final first = DateTime(date.year, date.month + months);
  final lastDay = DateTime(first.year, first.month + 1, 0).day;
  return DateTime(
    first.year,
    first.month,
    date.day > lastDay ? lastDay : date.day,
    date.hour,
    date.minute,
    date.second,
  );
}
