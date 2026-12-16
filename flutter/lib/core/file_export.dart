import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';

/// Hands a generated file to the user: the share sheet on phones (save to
/// Files / Drive, send by mail…), a "Save as" dialog on desktop, a download
/// on the web. Returns false when the user cancelled.
Future<bool> exportFile({
  required String fileName,
  required Uint8List bytes,
  required String mimeType,
}) async {
  final mobile = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  if (mobile) {
    final result = await SharePlus.instance.share(ShareParams(
      files: [XFile.fromData(bytes, name: fileName, mimeType: mimeType)],
      fileNameOverrides: [fileName],
      subject: fileName,
    ));
    return result.status != ShareResultStatus.dismissed;
  }
  final path = await FilePicker.platform.saveFile(
    fileName: fileName,
    bytes: bytes,
  );
  // The web download returns no path but still saves the file.
  return kIsWeb || path != null;
}

/// Lets the user pick a JSON backup and returns its text, or null when
/// cancelled.
Future<String?> pickJsonFile() async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: const ['json'],
    withData: true,
  );
  final bytes = result?.files.single.bytes;
  if (bytes == null) return null;
  return utf8.decode(bytes, allowMalformed: true);
}
