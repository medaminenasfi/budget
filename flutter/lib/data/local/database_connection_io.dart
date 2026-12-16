import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Opens the app database, or the separate demo database when [demo] is set.
LazyDatabase openDatabaseConnection({bool demo = false}) {
  return LazyDatabase(() async {
    final directory = await getApplicationDocumentsDirectory();
    final name =
        demo ? 'smart_budget_demo.sqlite' : 'smart_budget_manager.sqlite';
    final file = File(p.join(directory.path, name));
    return NativeDatabase.createInBackground(file);
  });
}
