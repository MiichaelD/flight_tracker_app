import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'image_exporter.dart';

/// Triggers an instant browser PNG download via Blob URL + `<a download>`.
/// Works reliably on both HTTPS and plain `http://` Tailscale origins.
Future<ImageExportResult> exportPngBytesImpl(
  Uint8List pngBytes, {
  required String filename,
}) async {
  try {
    final blob = web.Blob(
      <JSAny>[pngBytes.toJS].toJS,
      web.BlobPropertyBag(type: 'image/png'),
    );
    final url = web.URL.createObjectURL(blob);
    final anchor =
        web.document.createElement('a') as web.HTMLAnchorElement;
    anchor.href = url;
    anchor.download = filename;
    anchor.style.display = 'none';

    final body = web.document.body;
    if (body == null) {
      web.URL.revokeObjectURL(url);
      return const ImageExportResult(success: false, isWebDownload: true);
    }

    body.append(anchor);
    try {
      anchor.click();
    } finally {
      anchor.remove();
      Future<void>.delayed(
        const Duration(seconds: 2),
        () => web.URL.revokeObjectURL(url),
      );
    }

    return ImageExportResult(
      success: true,
      isWebDownload: true,
      savedPathOrFilename: filename,
    );
  } catch (_) {
    return const ImageExportResult(success: false, isWebDownload: true);
  }
}
