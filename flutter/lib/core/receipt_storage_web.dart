import 'package:flutter/material.dart';

/// On the web the picker returns a blob URL; there is no documents folder.
Future<String> persistReceipt(String sourcePath) async => sourcePath;

Future<void> deleteReceipt(String? path) async {}

ImageProvider? receiptImage(String? path) {
  if (path == null || path.isEmpty) return null;
  return NetworkImage(path);
}
