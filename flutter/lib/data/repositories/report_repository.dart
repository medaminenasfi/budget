import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:drift/drift.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../local/database.dart';

enum ReportFormat { csv, pdf }

/// Which records a report covers. A null [categoryType] means the full app.
class ReportScope {
  const ReportScope({this.categoryType, this.from, this.to});

  /// 'monthly', 'special', 'travel', 'savings', 'debt' or null for all.
  final String? categoryType;

  /// Inclusive start / exclusive end; null means unbounded.
  final DateTime? from;
  final DateTime? to;

  bool includes(String type) => categoryType == null || categoryType == type;

  bool inRange(DateTime date) =>
      (from == null || !date.isBefore(from!)) &&
      (to == null || date.isBefore(to!));
}

/// One finished report file.
class ReportFile {
  ReportFile(this.fileName, this.bytes, this.mimeType);
  final String fileName;
  final Uint8List bytes;
  final String mimeType;
}

/// Minor units → major units string: TND has 3 decimals, others 2.
String formatMinor(int minor, String currency) {
  final digits = currency == 'TND' ? 3 : 2;
  final divisor = currency == 'TND' ? 1000 : 100;
  return (minor / divisor).toStringAsFixed(digits);
}

String _date(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

const _categoryNames = {
  'monthly': 'Monthly Expenses',
  'special': 'Special Purchases',
  'travel': 'Travel',
  'savings': 'Savings',
  'debt': 'Debt Tracker',
};

/// CSV / PDF export per category or for the whole app (spec §6, Phase 7).
class ReportRepository {
  ReportRepository(this._db);

  final AppDatabase _db;

  static const transactionHeader = [
    'Date',
    'Category',
    'Title',
    'Subcategory',
    'Trip',
    'Amount',
    'Currency',
    'Rate',
    'Amount (TND)',
    'Purchased',
  ];

  static const debtHeader = [
    'Created',
    'Person',
    'Direction',
    'Amount',
    'Currency',
    'Amount (TND)',
    'Due',
    'Settled',
  ];

  /// Transaction rows (without header), oldest first.
  Future<List<List<String>>> transactionRows(ReportScope scope) async {
    final categories = {
      for (final c in await _db.select(_db.categories).get()) c.id: c.type
    };
    final trips = {
      for (final t in await _db.select(_db.trips).get()) t.id: t.destination
    };
    final rows = await (_db.select(_db.budgetTransactions)
          ..orderBy([(t) => OrderingTerm.asc(t.date)]))
        .get();
    return [
      for (final t in rows)
        if (scope.includes(categories[t.categoryId] ?? '') &&
            categories[t.categoryId] != 'debt' &&
            scope.inRange(t.date))
          [
            _date(t.date),
            _categoryNames[categories[t.categoryId]] ??
                categories[t.categoryId] ??
                '',
            t.title,
            t.subcategory ?? '',
            t.tripId == null ? '' : trips[t.tripId] ?? '',
            formatMinor(t.amountMinor, t.currency),
            t.currency,
            t.exchangeRate.toString(),
            formatMinor(t.convertedAmountMinor, 'TND'),
            categories[t.categoryId] == 'special'
                ? (t.isPurchased ? 'yes' : 'no')
                : '',
          ],
    ];
  }

  /// Debt rows (without header), oldest first. Empty unless the scope
  /// covers the debt tracker.
  Future<List<List<String>>> debtRows(ReportScope scope) async {
    if (!scope.includes('debt')) return const [];
    final debts = await (_db.select(_db.debts)
          ..orderBy([(d) => OrderingTerm.asc(d.dateCreated)]))
        .get();
    return [
      for (final d in debts)
        if (scope.inRange(d.dateCreated))
          [
            _date(d.dateCreated),
            d.personName,
            d.direction == 'i_owe' ? 'I owe' : 'Owed to me',
            formatMinor(d.amountMinor, d.currency),
            d.currency,
            formatMinor(d.convertedAmountMinor, 'TND'),
            d.dueDate == null ? '' : _date(d.dueDate!),
            d.settled ? 'yes' : 'no',
          ],
    ];
  }

  String _baseName(ReportScope scope, DateTime now) {
    final what = scope.categoryType ?? 'full';
    return 'budget_report_${what}_${_date(now)}';
  }

  Future<ReportFile> build(ReportScope scope, ReportFormat format,
      {DateTime? now}) async {
    now ??= DateTime.now();
    final transactions = await transactionRows(scope);
    final debts = await debtRows(scope);
    final name = _baseName(scope, now);
    switch (format) {
      case ReportFormat.csv:
        return ReportFile('$name.csv', _csv(scope, transactions, debts),
            'text/csv');
      case ReportFormat.pdf:
        return ReportFile('$name.pdf',
            await _pdf(scope, transactions, debts, now), 'application/pdf');
    }
  }

  Uint8List _csv(ReportScope scope, List<List<String>> transactions,
      List<List<String>> debts) {
    final rows = <List<String>>[];
    if (scope.categoryType != 'debt') {
      rows
        ..add(transactionHeader)
        ..addAll(transactions);
    }
    if (debts.isNotEmpty || scope.categoryType == 'debt') {
      if (rows.isNotEmpty) rows.add(const []);
      rows
        ..add(debtHeader)
        ..addAll(debts);
    }
    // BOM so Excel opens the UTF-8 file (Arabic / accented titles) correctly.
    return Uint8List.fromList(
        [0xEF, 0xBB, 0xBF, ...utf8.encode(Csv().encode(rows))]);
  }

  Future<Uint8List> _pdf(ReportScope scope, List<List<String>> transactions,
      List<List<String>> debts, DateTime now) async {
    final title = scope.categoryType == null
        ? 'Smart Budget Manager - Full report'
        : 'Smart Budget Manager - ${_categoryNames[scope.categoryType] ?? scope.categoryType}';
    final period = [
      if (scope.from != null) 'from ${_date(scope.from!)}',
      if (scope.to != null)
        'to ${_date(scope.to!.subtract(const Duration(days: 1)))}',
    ].join(' ');
    final totalTnd = transactions.fold<double>(
        0, (sum, row) => sum + (double.tryParse(row[8]) ?? 0));

    final doc = pw.Document(title: title);
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      build: (context) => [
        pw.Header(level: 0, text: title),
        pw.Text('Generated ${_date(now)}${period.isEmpty ? '' : ' - $period'}'),
        pw.SizedBox(height: 12),
        if (scope.categoryType != 'debt') ...[
          pw.Header(level: 1, text: 'Transactions (${transactions.length})'),
          if (transactions.isEmpty)
            pw.Text('No transactions.')
          else
            pw.TableHelper.fromTextArray(
              headers: transactionHeader,
              data: transactions,
              cellStyle: const pw.TextStyle(fontSize: 8),
              headerStyle:
                  const pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
            ),
          pw.SizedBox(height: 6),
          pw.Text('Total: ${totalTnd.toStringAsFixed(3)} TND',
              style: const pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        ],
        if (scope.includes('debt')) ...[
          pw.SizedBox(height: 12),
          pw.Header(level: 1, text: 'Debts (${debts.length})'),
          if (debts.isEmpty)
            pw.Text('No debts.')
          else
            pw.TableHelper.fromTextArray(
              headers: debtHeader,
              data: debts,
              cellStyle: const pw.TextStyle(fontSize: 8),
              headerStyle:
                  const pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
            ),
        ],
      ],
    ));
    return doc.save();
  }
}

