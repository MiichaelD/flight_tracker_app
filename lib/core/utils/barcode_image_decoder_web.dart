import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'barcode_image_decoder.dart';

@JS('BarcodeDetector')
extension type _JSBarcodeDetector._(JSObject _) implements JSObject {
  external factory _JSBarcodeDetector(JSObject options);
  external JSPromise<JSArray<JSObject>> detect(JSAny image);
}

@JS('createImageBitmap')
external JSPromise<JSAny> _createImageBitmap(web.Blob blob);

/// Uses the browser's native hardware-accelerated `BarcodeDetector` API
/// (available in Chrome on Android, Chrome Desktop, and Edge) to decode
/// Aztec, QR, and PDF417 boarding pass barcodes from screenshots/photos.
Future<BarcodeDecodeResult> decodeImageBytesImpl(
  Uint8List bytes, {
  String mimeType = 'image/png',
}) async {
  try {
    final hasDetector = globalContext.hasProperty('BarcodeDetector'.toJS).toDart;
    if (!hasDetector) {
      return const BarcodeDecodeResult(
        status: BarcodeDecodeStatus.unsupportedPlatform,
      );
    }

    final options = <String, Object>{
      'formats': <String>['aztec', 'qr_code', 'pdf417', 'code_128'],
    }.jsify() as JSObject;

    final detector = _JSBarcodeDetector(options);
    final blobParts = <JSAny>[bytes.toJS].toJS;
    final blob = web.Blob(blobParts, web.BlobPropertyBag(type: mimeType));
    final bitmap = await _createImageBitmap(blob).toDart;
    final detected = (await detector.detect(bitmap).toDart).toDart;

    final values = <String>[];
    for (final item in detected) {
      final raw = item.getProperty('rawValue'.toJS);
      if (raw != null && raw.isA<JSString>()) {
        final str = (raw as JSString).toDart.trim();
        if (str.isNotEmpty) values.add(str);
      }
    }

    if (values.isEmpty) {
      return const BarcodeDecodeResult(
        status: BarcodeDecodeStatus.noBarcodeFound,
      );
    }
    return BarcodeDecodeResult(
      status: BarcodeDecodeStatus.found,
      rawValues: values,
    );
  } catch (e) {
    return BarcodeDecodeResult(
      status: BarcodeDecodeStatus.error,
      errorMessage: '$e',
    );
  }
}
