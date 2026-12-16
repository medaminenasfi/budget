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

  /// 'monthly', 'special', 'travel', 'savings' or null for all.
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
String reportAmount(int minor, String currency) {
  final digits = currency == 'TND' ? 3 : 2;
  final divisor = currency == 'TND' ? 1000 : 100;
  return (minor / divisor).toStringAsFixed(digits);
}

String _date(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// Categories that appear in reports (the debt tracker was removed).
const reportCategories = {
  'monthly': 'Monthly Expenses',
  'special': 'Special Purchases',
  'travel': 'Travel',
  'savings': 'Savings',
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
        if (reportCategories.containsKey(categories[t.categoryId]) &&
            scope.includes(categories[t.categoryId]!) &&
            scope.inRange(t.date))
          [
            _date(t.date),
            reportCategories[categories[t.categoryId]]!,
            t.title,
            t.subcategory ?? '',
            t.tripId == null ? '' : trips[t.tripId] ?? '',
            reportAmount(t.amountMinor, t.currency),
            t.currency,
            t.exchangeRate.toString(),
            reportAmount(t.convertedAmountMinor, 'TND'),
            categories[t.categoryId] == 'special'
                ? (t.isPurchased ? 'yes' : 'no')
                : '',
          ],
    ];
  }

  Future<ReportFile> build(ReportScope scope, ReportFormat format,
      {DateTime? now}) async {
    now ??= DateTime.now();
    final rows = await transactionRows(scope);
    final name = 'budget_report_${scope.categoryType ?? 'full'}_${_date(now)}';
    switch (format) {
      case ReportFormat.csv:
        return ReportFile('$name.csv', _csv(rows), 'text/csv');
      case ReportFormat.pdf:
        return ReportFile(
            '$name.pdf', await _pdf(scope, rows, now), 'application/pdf');
    }
  }

  Uint8List _csv(List<List<String>> rows) {
    // BOM so Excel opens the UTF-8 file (Arabic / accented titles) correctly.
    return Uint8List.fromList([
      0xEF,
      0xBB,
      0xBF,
      ...utf8.encode(Csv().encode([transactionHeader, ...rows])),
    ]);
  }

  Future<Uint8List> _pdf(
      ReportScope scope, List<List<String>> rows, DateTime now) async {
    final title = scope.categoryType == null
        ? 'Smart Budget Manager - Full report'
        : 'Smart Budget Manager - ${reportCategories[scope.categoryType] ?? scope.categoryType}';
    final period = [
      if (scope.from != null) 'from ${_date(scope.from!)}',
      if (scope.to != null)
        'to ${_date(scope.to!.subtract(const Duration(days: 1)))}',
    ].join(' ');
    final totalTnd = rows.fold<double>(
        0, (sum, row) => sum + (double.tryParse(row[8]) ?? 0));
    const teal = PdfColor.fromInt(0xFF4F46E5);

    final doc = pw.Document(title: title);
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      build: (context) => [
        pw.Text(title,
            style: const pw.TextStyle(
                fontSize: 20, fontWeight: pw.FontWeight.bold, color: teal)),
        pw.SizedBox(height: 4),
        pw.Text('Generated ${_date(now)}${period.isEmpty ? '' : ' - $period'}',
            style: const pw.TextStyle(color: PdfColors.grey700)),
        pw.SizedBox(height: 16),
        if (rows.isEmpty)
          pw.Text('No transactions.')
        else
          pw.TableHelper.fromTextArray(
            headers: transactionHeader,
            data: rows,
            border: null,
            headerDecoration: const pw.BoxDecoration(color: teal),
            headerStyle: const pw.TextStyle(
                fontSize: 8,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white),
            cellStyle: const pw.TextStyle(fontSize: 8),
            rowDecoration: const pw.BoxDecoration(
                border: pw.Border(
                    bottom:
                        pw.BorderSide(color: PdfColors.grey300, width: .5))),
          ),
        pw.SizedBox(height: 10),
        pw.Text(
            '${rows.length} transactions - Total: '
            '${totalTnd.toStringAsFixed(3)} TND',
            style: const pw.TextStyle(fontWeight: pw.FontWeight.bold)),
      ],
    ));
    return doc.save();
  }
}
