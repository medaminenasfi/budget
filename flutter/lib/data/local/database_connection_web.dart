import 'package:drift/drift.dart';
// Drift's legacy WebDatabase is retained here for Flutter 3.24 web support.
// ignore: deprecated_member_use
import 'package:drift/web.dart';

/// Opens the app database, or the separate demo database when [demo] is set.
QueryExecutor openDatabaseConnection({bool demo = false}) {
  return WebDatabase(demo ? 'smart_budget_demo' : 'smart_budget_manager');
}
