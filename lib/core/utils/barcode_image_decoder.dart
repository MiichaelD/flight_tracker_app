import 'dart:typed_data';

import 'barcode_image_decoder_stub.dart'
    if (dart.library.js_interop) 'barcode_image_decoder_web.dart' as impl;

enum BarcodeDecodeStatus {
  found,
  noBarcodeFound,
  unsupportedPlatform,
  error,
}

class BarcodeDecodeResult {
  const BarcodeDecodeResult({
    required this.status,
    this.rawValues = const <String>[],
    this.errorMessage,
  });

  final BarcodeDecodeStatus status;
  final List<String> rawValues;
  final String? errorMessage;

  bool get hasBarcodes => status == BarcodeDecodeStatus.found && rawValues.isNotEmpty;
}

/// Cross-platform barcode decoder for boarding pass screenshots & photos
/// (Aztec, QR, PDF417). Uses the browser's native `BarcodeDetector` API on
/// Web (Chrome Android / Desktop / Edge) with zero external JS bundles.
abstract final class BarcodeImageDecoder {
  static Future<BarcodeDecodeResult> decodeImageBytes(
    Uint8List bytes, {
    String mimeType = 'image/png',
  }) {
    return impl.decodeImageBytesImpl(bytes, mimeType: mimeType);
  }
}
