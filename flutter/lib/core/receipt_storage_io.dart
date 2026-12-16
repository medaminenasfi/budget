import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Copies a picked image into the app's documents folder (spec §7), so the
/// receipt survives after the picker's temporary file is cleaned up.
Future<String> persistReceipt(String sourcePath) async {
  final documents = await getApplicationDocumentsDirectory();
  final folder = Directory(p.join(documents.path, 'receipts'));
  if (!folder.existsSync()) folder.createSync(recursive: true);
  final name =
      'receipt_${DateTime.now().microsecondsSinceEpoch}${p.extension(sourcePath)}';
  final copy = await File(sourcePath).copy(p.join(folder.path, name));
  return copy.path;
}

/// Deletes a stored receipt. Files outside the receipts folder are left alone.
Future<void> deleteReceipt(String? path) async {
  if (path == null || !path.contains('${p.separator}receipts${p.separator}')) {
    return;
  }
  final file = File(path);
  if (file.existsSync()) await file.delete();
}

ImageProvider? receiptImage(String? path) {
  if (path == null || path.isEmpty) return null;
  final file = File(path);
  return file.existsSync() ? FileImage(file) : null;
}
