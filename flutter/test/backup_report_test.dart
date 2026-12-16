import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_budget_manager/data/local/database.dart';
import 'package:smart_budget_manager/data/repositories/backup_repository.dart';
import 'package:smart_budget_manager/data/repositories/budget_repository.dart';
import 'package:smart_budget_manager/data/repositories/report_repository.dart';

void main() {
  late AppDatabase db;
  late BudgetRepository repo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.seedCategories();
    repo = BudgetRepository(db);
  });

  tearDown(() => db.close());

  Future<void> seed() async {
    final june = DateTime(2026, 6, 10);
    await repo.setMonthlyBudget(amountMinor: 500000, period: june);
    await repo.addMonthlyExpense(
      title: 'Groceries "big", run',
      amountMinor: 42500,
      date: june,
      subcategory: 'Groceries',
      currency: 'TND',
    );
    await repo.addDebt(
      personName: 'Sami',
      direction: 'i_owe',
      amountMinor: 150000,
      currency: 'TND',
    );
  }

  group('backup', () {
    test('export then restore into a fresh database keeps every row', () async {
      await seed();
      final json = await BackupRepository(db).exportJson();
      final doc = jsonDecode(json) as Map<String, dynamic>;
      expect(doc['format'], BackupRepository.format);
      expect((doc['tables']['transactions'] as List), hasLength(1));

      final other = AppDatabase(NativeDatabase.memory());
      addTearDown(other.close);
      final restored = await BackupRepository(other).restoreJson(json);
      expect(restored, greaterThan(0));

      final otherRepo = BudgetRepository(other);
      final expenses = await otherRepo.monthlyExpenses(DateTime(2026, 6));
      expect(expenses.single.title, 'Groceries "big", run');
      expect(expenses.single.amountMinor, 42500);
      expect(await otherRepo.monthlyBudget(DateTime(2026, 6)), 500000);
      expect((await otherRepo.debts()).single.personName, 'Sami');
    });

    test('restore replaces existing data instead of duplicating it', () async {
      await seed();
      final json = await BackupRepository(db).exportJson();
      await BackupRepository(db).restoreJson(json);
      await BackupRepository(db).restoreJson(json);
      expect(await repo.monthlyExpenses(DateTime(2026, 6)), hasLength(1));
      expect(await repo.debts(), hasLength(1));
    });

    test('a bad file is rejected and leaves data untouched', () async {
      await seed();
      final backup = BackupRepository(db);
      expect(() => backup.restoreJson('not json'),
          throwsA(isA<BackupFormatException>()));
      expect(() => backup.restoreJson('{"format":"other"}'),
          throwsA(isA<BackupFormatException>()));
      expect(
          () => backup.restoreJson(jsonEncode({
                'format': BackupRepository.format,
                'version': BackupRepository.formatVersion,
                'tables': {
                  'transactions': [
                    {'id': 'oops'}
                  ]
                },
              })),
          throwsA(isA<BackupFormatException>()));
      expect(await repo.monthlyExpenses(DateTime(2026, 6)), hasLength(1));
    });
  });

  group('reports', () {
    test('CSV for monthly expenses quotes titles', () async {
      await seed();
      final file = await ReportRepository(db).build(
          const ReportScope(categoryType: 'monthly'), ReportFormat.csv,
          now: DateTime(2026, 6, 30));
      expect(file.fileName, 'budget_report_monthly_2026-06-30.csv');
      final text = utf8.decode(file.bytes.sublist(3)); // skip BOM
      expect(text, contains('Date,Category,Title'));
      expect(text, contains('"Groceries ""big"", run"'));
      expect(text, contains('42.500'));
      expect(text, isNot(contains('Sami')));
    });

    test('period filter excludes other months; debts never appear',
        () async {
      await seed();
      final reports = ReportRepository(db);
      final june = ReportScope(from: DateTime(2026, 6), to: DateTime(2026, 7));
      expect(await reports.transactionRows(june), hasLength(1));
      final july = ReportScope(from: DateTime(2026, 7), to: DateTime(2026, 8));
      expect(await reports.transactionRows(july), isEmpty);
      final file =
          await reports.build(const ReportScope(), ReportFormat.csv);
      expect(utf8.decode(file.bytes.sublist(3)), isNot(contains('Sami')));
    });

    test('PDF is generated', () async {
      await seed();
      final file = await ReportRepository(db)
          .build(const ReportScope(), ReportFormat.pdf);
      expect(file.mimeType, 'application/pdf');
      expect(String.fromCharCodes(file.bytes.take(4)), '%PDF');
    });
  });
}
