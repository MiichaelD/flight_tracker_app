import 'dart:typed_data';

import 'image_exporter_stub.dart'
    if (dart.library.js_interop) 'image_exporter_web.dart'
    if (dart.library.io) 'image_exporter_io.dart';

/// Result of exporting a rendered PNG image (M17 Year in Review Passport).
class ImageExportResult {
  const ImageExportResult({
    required this.success,
    required this.isWebDownload,
    this.savedPathOrFilename,
  });

  final bool success;
  final bool isWebDownload;
  final String? savedPathOrFilename;
}

/// Cross-platform PNG exporter using zero extra pub packages:
/// - Web: Blob URL + `<a download>` click (works on both HTTPS & HTTP Tailscale)
/// - Mobile/Desktop: Saves PNG into the app documents/temp directory via `dart:io`.
abstract final class ImageExporter {
  static Future<ImageExportResult> exportPngBytes(
    Uint8List pngBytes, {
    required String filename,
  }) {
    return exportPngBytesImpl(pngBytes, filename: filename);
  }
}
