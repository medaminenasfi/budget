import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_budget_manager/data/local/database.dart';
import 'package:smart_budget_manager/data/repositories/budget_repository.dart';

/// The schema as it shipped at version 6 (before recurring_rule_id,
/// savings_goal_id, original_amount_minor and the contributions table).
const _v6Schema = [
  'CREATE TABLE "categories" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "type" TEXT NOT NULL, "name" TEXT NOT NULL, "icon" TEXT NOT NULL, "color_value" INTEGER NOT NULL)',
  'CREATE TABLE "budgets" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "category_id" INTEGER NOT NULL REFERENCES categories (id), "amount_minor" INTEGER NOT NULL, "currency" TEXT NOT NULL DEFAULT \'TND\', "period_month" INTEGER NOT NULL, "period_year" INTEGER NOT NULL, "scope_id" INTEGER NOT NULL DEFAULT 0, "period_start" INTEGER NOT NULL, "period_end" INTEGER NULL)',
  'CREATE TABLE "trips" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "destination" TEXT NOT NULL, "start_date" INTEGER NOT NULL, "end_date" INTEGER NOT NULL, "budget_id" INTEGER NOT NULL REFERENCES budgets (id))',
  'CREATE TABLE "transactions" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "category_id" INTEGER NOT NULL REFERENCES categories (id), "trip_id" INTEGER NULL REFERENCES trips (id), "title" TEXT NOT NULL, "subcategory" TEXT NULL, "amount_minor" INTEGER NOT NULL, "currency" TEXT NOT NULL DEFAULT \'TND\', "converted_amount_minor" INTEGER NOT NULL, "exchange_rate" REAL NOT NULL DEFAULT 1.0, "date" INTEGER NOT NULL, "is_purchased" INTEGER NOT NULL DEFAULT 0, "is_recurring" INTEGER NOT NULL DEFAULT 0, "receipt_photo_path" TEXT NULL, "notes" TEXT NULL)',
  'CREATE TABLE "exchange_rates" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "base_currency" TEXT NOT NULL DEFAULT \'TND\', "target_currency" TEXT NOT NULL, "rate" REAL NOT NULL, "updated_at" INTEGER NOT NULL)',
  'CREATE TABLE "debts" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "person_name" TEXT NOT NULL, "direction" TEXT NOT NULL, "amount_minor" INTEGER NOT NULL, "currency" TEXT NOT NULL DEFAULT \'TND\', "converted_amount_minor" INTEGER NOT NULL, "exchange_rate" REAL NOT NULL DEFAULT 1.0, "date_created" INTEGER NOT NULL, "due_date" INTEGER NULL, "settled" INTEGER NOT NULL DEFAULT 0, "notes" TEXT NULL)',
  'CREATE TABLE "recurring_rules" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "title" TEXT NOT NULL, "category_id" INTEGER NOT NULL REFERENCES categories (id), "subcategory" TEXT NULL, "amount_minor" INTEGER NOT NULL, "currency" TEXT NOT NULL DEFAULT \'TND\', "exchange_rate" REAL NOT NULL DEFAULT 1.0, "frequency" TEXT NOT NULL, "next_due_date" INTEGER NOT NULL, "active" INTEGER NOT NULL DEFAULT 1)',
  'CREATE TABLE "user_profiles" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL, "email" TEXT NOT NULL, "password_hash" TEXT NULL, "region" TEXT NOT NULL DEFAULT \'Tunisia\', "avatar_path" TEXT NULL, "is_google_account" INTEGER NOT NULL DEFAULT 0, "google_id" TEXT NULL, "created_at" INTEGER NOT NULL)',
  'CREATE TABLE "app_settings" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "key" TEXT NOT NULL UNIQUE, "value" TEXT NOT NULL)',
];

void main() {
  test('upgrading from v6 moves legacy data and drops the debt tracker', () async {
    final jan31 = DateTime(2026, 1, 31).millisecondsSinceEpoch ~/ 1000;
    final db = AppDatabase(NativeDatabase.memory(setup: (raw) {
      for (final statement in _v6Schema) {
        raw.execute(statement);
      }
      raw.execute(
          "INSERT INTO categories (id, type, name, icon, color_value) VALUES "
          "(1, 'monthly', 'Monthly Expenses', 'calendar_month', 0), "
          "(4, 'savings', 'Savings', 'savings', 0), "
          "(5, 'debt', 'Debt Tracker', 'account_balance', 0)");
      raw.execute(
          "INSERT INTO recurring_rules (id, title, category_id, amount_minor, "
          "frequency, next_due_date) VALUES (7, 'Rent', 1, 500000, 'monthly', "
          "$jan31)");
      raw.execute("INSERT INTO transactions (category_id, title, amount_minor, "
          "converted_amount_minor, date, is_recurring, notes) VALUES "
          "(1, 'Rent', 500000, 500000, $jan31, 1, "
          "'recurring-rule:7:1769814000000000')");
      raw.execute(
          "INSERT INTO transactions (id, category_id, title, amount_minor, "
          "currency, converted_amount_minor, exchange_rate, date, notes) "
          "VALUES (20, 4, 'Trip fund', 10000, 'EUR', 34000, 3.4, $jan31, "
          "'saved:2500')");
      raw.execute("INSERT INTO debts (person_name, direction, amount_minor, "
          "converted_amount_minor, date_created) VALUES "
          "('Sami', 'i_owe', 7000, 7000, $jan31)");
      raw.execute('PRAGMA user_version = 6');
    }));
    addTearDown(db.close);

    final recurring = await (db.select(db.budgetTransactions)
          ..where((row) => row.isRecurring.equals(true)))
        .getSingle();
    expect(recurring.recurringRuleId, 7);
    expect(recurring.notes, isNull);

    // v8: the Debt Tracker table and its unused category are gone.
    final tables = await db
        .customSelect("SELECT name FROM sqlite_master WHERE name = 'debts'")
        .get();
    expect(tables, isEmpty);
    final debtCategories = await (db.select(db.categories)
          ..where((c) => c.type.equals('debt')))
        .get();
    expect(debtCategories, isEmpty);

    final rule = await db.select(db.recurringRules).getSingle();
    expect(rule.savingsGoalId, isNull);

    final log = await BudgetRepository(db).contributions(20);
    expect(log.single.amountMinor, 2500);
    // 25.00 EUR × 3.4 = 85.000 TND
    expect(log.single.convertedAmountMinor, 85000);
  });
}
