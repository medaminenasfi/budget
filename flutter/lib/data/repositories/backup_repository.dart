import 'dart:convert';

import 'package:drift/drift.dart';

import '../local/database.dart';

/// Thrown when a backup file cannot be read or belongs to another app.
class BackupFormatException implements Exception {
  BackupFormatException(this.message);
  final String message;

  @override
  String toString() => 'BackupFormatException: $message';
}

/// Local JSON backup / restore (spec §7, Phase 7).
///
/// Only the money data is included. User accounts (password hashes) and app
/// settings stay on the device, and receipt photos are not copied: a restored
/// receipt path only works on the device that took the photo.
class BackupRepository {
  BackupRepository(this._db);

  final AppDatabase _db;

  static const format = 'smart_budget_manager_backup';
  static const formatVersion = 1;

  /// Tables in foreign-key order: parents before children. Restore inserts in
  /// this order and deletes in the reverse order.
  List<TableInfo<Table, dynamic>> get _tables => [
        _db.categories,
        _db.recurringRules,
        _db.budgets,
        _db.trips,
        _db.budgetTransactions,
        _db.contributions,
        _db.exchangeRates,
      ];

  /// Every backed-up table as one JSON document.
  Future<String> exportJson({DateTime? now}) async {
    final tables = <String, dynamic>{};
    for (final table in _tables) {
      final rows = await _db.select(table).get();
      tables[table.actualTableName] =
          rows.map((row) => (row as DataClass).toJson()).toList();
    }
    return const JsonEncoder.withIndent('  ').convert({
      'format': format,
      'version': formatVersion,
      'schemaVersion': _db.schemaVersion,
      'exportedAt': (now ?? DateTime.now()).toIso8601String(),
      'tables': tables,
    });
  }

  /// Replaces all money data with the backup's content, in one transaction:
  /// a file that fails half-way leaves the current data untouched.
  ///
  /// Records keep their backup ids, so links between them (trip → budget,
  /// expense → trip, contribution → goal) stay intact. Returns the number of
  /// rows restored.
  Future<int> restoreJson(String source) async {
    final Map<String, dynamic> document;
    try {
      document = jsonDecode(source) as Map<String, dynamic>;
    } catch (_) {
      throw BackupFormatException('Not a JSON object');
    }
    if (document['format'] != format) {
      throw BackupFormatException('Not a Smart Budget Manager backup');
    }
    final version = document['version'];
    if (version is! int || version > formatVersion) {
      throw BackupFormatException('Backup made by a newer app version');
    }
    final tables = document['tables'];
    if (tables is! Map<String, dynamic>) {
      throw BackupFormatException('Missing tables');
    }

    // Parse everything before touching the database.
    final parsed = <TableInfo<Table, dynamic>, List<Insertable>>{};
    for (final table in _tables) {
      final rows = tables[table.actualTableName] ?? const [];
      if (rows is! List) {
        throw BackupFormatException('Bad table ${table.actualTableName}');
      }
      try {
        parsed[table] = [
          for (final row in rows)
            _fromJson(table, Map<String, dynamic>.from(row as Map)),
        ];
      } catch (e) {
        throw BackupFormatException('Bad row in ${table.actualTableName}: $e');
      }
    }

    var count = 0;
    await _db.transaction(() async {
      for (final table in _tables.reversed) {
        await _db.delete(table).go();
      }
      for (final table in _tables) {
        final rows = parsed[table]!;
        if (rows.isEmpty) continue;
        await _db.batch((batch) =>
            batch.insertAll(table, rows, mode: InsertMode.insertOrReplace));
        count += rows.length;
      }
      // Backups made before the Debt Tracker was removed still carry its
      // category; drop it unless something refers to it.
      await _db.customStatement(
        "DELETE FROM categories WHERE type = 'debt' "
        'AND id NOT IN (SELECT category_id FROM transactions) '
        'AND id NOT IN (SELECT category_id FROM budgets) '
        'AND id NOT IN (SELECT category_id FROM recurring_rules)',
      );
    });
    return count;
  }

  Insertable _fromJson(TableInfo table, Map<String, dynamic> json) {
    if (table == _db.categories) return Category.fromJson(json);
    if (table == _db.recurringRules) return RecurringRule.fromJson(json);
    if (table == _db.budgets) return Budget.fromJson(json);
    if (table == _db.trips) return Trip.fromJson(json);
    if (table == _db.budgetTransactions) {
      return BudgetTransaction.fromJson(json);
    }
    if (table == _db.contributions) return Contribution.fromJson(json);
    if (table == _db.exchangeRates) return ExchangeRate.fromJson(json);
    throw StateError('Unknown table ${table.actualTableName}');
  }
}
