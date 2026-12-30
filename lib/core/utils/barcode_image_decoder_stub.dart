import 'dart:typed_data';

import 'barcode_image_decoder.dart';

Future<BarcodeDecodeResult> decodeImageBytesImpl(
  Uint8List bytes, {
  String mimeType = 'image/png',
}) async {
  // Native mobile screenshot scanning can be added via ML Kit / Vision when
  // shipping store builds; .pkpass & pasted BCBP payloads work offline everywhere.
  return const BarcodeDecodeResult(
    status: BarcodeDecodeStatus.unsupportedPlatform,
  );
}
