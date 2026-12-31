import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'image_exporter.dart';

/// Saves PNG bytes to the device's documents (or temp) directory.
Future<ImageExportResult> exportPngBytesImpl(
  Uint8List pngBytes, {
  required String filename,
}) async {
  try {
    Directory dir;
    try {
      dir = await getApplicationDocumentsDirectory();
    } catch (_) {
      dir = Directory.systemTemp;
    }
    final safeName = filename.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final file = File(p.join(dir.path, safeName));
    await file.writeAsBytes(pngBytes, flush: true);
    return ImageExportResult(
      success: true,
      isWebDownload: false,
      savedPathOrFilename: file.path,
    );
  } catch (_) {
    return const ImageExportResult(success: false, isWebDownload: false);
  }
}
