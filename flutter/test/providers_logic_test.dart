import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_budget_manager/data/local/database.dart';
import 'package:smart_budget_manager/data/repositories/budget_repository.dart';
import 'package:smart_budget_manager/logic/budget_providers.dart';

BudgetTransaction tx(
  int id,
  String title, {
  String currency = 'TND',
  int converted = 1000,
  String? subcategory,
  DateTime? date,
}) {
  return BudgetTransaction(
    id: id,
    categoryId: 1,
    title: title,
    subcategory: subcategory,
    amountMinor: converted,
    currency: currency,
    convertedAmountMinor: converted,
    exchangeRate: 1,
    date: date ?? DateTime(2026, 3, 10),
    isPurchased: false,
    isRecurring: false,
  );
}

void main() {
  group('budget alert crossing', () {
    test('notifies once per level and re-arms after dropping', () {
      // 85% used: first warning.
      var r = newlyCrossedAlerts(
        alerts: const [BudgetAlert(key: 'monthly:2026-3', percentUsed: 85)],
        notifiedLevels: const {},
        warnPercent: 80,
      );
      expect(r.toNotify, hasLength(1));
      expect(r.levels['monthly:2026-3'], 80);

      // Still 90%: no repeat on refresh.
      r = newlyCrossedAlerts(
        alerts: const [BudgetAlert(key: 'monthly:2026-3', percentUsed: 90)],
        notifiedLevels: r.levels,
        warnPercent: 80,
      );
      expect(r.toNotify, isEmpty);

      // 105%: over-budget alert fires.
      r = newlyCrossedAlerts(
        alerts: const [BudgetAlert(key: 'monthly:2026-3', percentUsed: 105)],
        notifiedLevels: r.levels,
        warnPercent: 80,
      );
      expect(r.toNotify, hasLength(1));
      expect(r.levels['monthly:2026-3'], 100);

      // Expense deleted: below threshold, the level resets.
      r = newlyCrossedAlerts(
        alerts: const [],
        notifiedLevels: r.levels,
        warnPercent: 80,
      );
      expect(r.levels['monthly:2026-3'], 0);
    });

    test('alertLevel honours a custom threshold', () {
      expect(alertLevel(60, 50), 50);
      expect(alertLevel(40, 50), 0);
      expect(alertLevel(100, 50), 100);
    });
  });

  group('filterTransactions', () {
    final items = [
      tx(1, 'Groceries', subcategory: 'Food', converted: 50000),
      tx(2, 'Hotel Paris', currency: 'EUR', converted: 340000),
      tx(3, 'Taxi',
          subcategory: 'Transport',
          converted: 8000,
          date: DateTime(2026, 3, 25)),
    ];

    test('search matches title and subcategory', () {
      expect(filterTransactions(items, query: 'hotel').map((e) => e.id), [2]);
      expect(filterTransactions(items, query: 'food').map((e) => e.id), [1]);
    });

    test('currency and TND amount range', () {
      expect(filterTransactions(items, currency: 'EUR').map((e) => e.id), [2]);
      expect(
        filterTransactions(items, minTndMinor: 10000, maxTndMinor: 100000)
            .map((e) => e.id),
        [1],
      );
    });

    test('date range includes the end day', () {
      final range = DateTimeRange(
        start: DateTime(2026, 3, 20),
        end: DateTime(2026, 3, 25),
      );
      expect(filterTransactions(items, dateRange: range).map((e) => e.id), [3]);
    });
  });

  test('parseCurrencyMinor uses the currency precision', () {
    expect(parseCurrencyMinor('12.5', 'TND'), 12500);
    expect(parseCurrencyMinor('12.5', 'EUR'), 1250);
    expect(parseCurrencyMinor('12,5', 'EUR'), 1250);
    expect(parseCurrencyMinor('abc', 'EUR'), isNull);
  });
}
