import 'dart:typed_data';

import 'image_exporter.dart';

Future<ImageExportResult> exportPngBytesImpl(
  Uint8List pngBytes, {
  required String filename,
}) async {
  return const ImageExportResult(
    success: false,
    isWebDownload: false,
  );
}
