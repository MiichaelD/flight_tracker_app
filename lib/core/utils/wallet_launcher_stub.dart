import 'package:flutter/services.dart';

import 'wallet_launcher.dart';

const MethodChannel _walletChannel =
    MethodChannel('com.example.flight_tracker/wallet');

Future<bool> openWalletImpl() async {
  try {
    final launched = await _walletChannel.invokeMethod<bool>('openWallet');
    return launched ?? false;
  } catch (_) {
    return false;
  }
}

Future<SharedBoardingPassPayload?> takePendingSharedPayloadImpl() async {
  try {
    final raw = await _walletChannel
        .invokeMapMethod<String, dynamic>('takePendingSharedPayload');
    return _parsePayloadMap(raw);
  } catch (_) {
    return null;
  }
}

void setSharedPayloadHandlerImpl(
  void Function(SharedBoardingPassPayload payload)? handler,
) {
  if (handler == null) {
    _walletChannel.setMethodCallHandler(null);
    return;
  }
  _walletChannel.setMethodCallHandler((MethodCall call) async {
    if (call.method == 'onSharedPayload' && call.arguments is Map) {
      final map = Map<String, dynamic>.from(call.arguments as Map);
      final parsed = _parsePayloadMap(map);
      if (parsed != null && !parsed.isEmpty) {
        handler(parsed);
      }
    }
  });
}

SharedBoardingPassPayload? _parsePayloadMap(Map<String, dynamic>? raw) {
  if (raw == null) return null;
  final text = raw['text'] as String?;
  final fileName = raw['fileName'] as String?;
  final bytes = raw['bytes'] as Uint8List?;
  final payload = SharedBoardingPassPayload(
    text: text,
    fileName: fileName,
    bytes: bytes,
  );
  return payload.isEmpty ? null : payload;
}
