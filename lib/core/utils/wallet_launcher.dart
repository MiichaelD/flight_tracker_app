import 'dart:typed_data';

import 'wallet_launcher_stub.dart'
    if (dart.library.js_interop) 'wallet_launcher_web.dart' as impl;

/// Incoming shared payload received via Android Share Sheet (`ACTION_SEND`)
/// for `.pkpass` files or boarding pass BCBP text.
class SharedBoardingPassPayload {
  const SharedBoardingPassPayload({
    this.text,
    this.fileName,
    this.bytes,
  });

  final String? text;
  final String? fileName;
  final Uint8List? bytes;

  bool get isEmpty =>
      (text == null || text!.trim().isEmpty) &&
      (bytes == null || bytes!.isEmpty);
}

/// Cross-platform launcher for Google Wallet (Android / Web) and Apple Wallet
/// (iOS), plus native share-sheet handoff for incoming boarding passes.
abstract final class WalletLauncher {
  static const String googleWalletWebUrl = 'https://wallet.google.com/wallet/home';

  /// Opens Google Wallet on Android (native app or fallback URL), Apple Wallet
  /// on iOS, or Google Wallet Web in a new browser tab.
  static Future<bool> openWallet() => impl.openWalletImpl();

  /// Fetches any pending boarding pass payload shared to the app on launch.
  static Future<SharedBoardingPassPayload?> takePendingSharedPayload() =>
      impl.takePendingSharedPayloadImpl();

  /// Registers a callback for new payloads shared while the app is open.
  static void setSharedPayloadHandler(
    void Function(SharedBoardingPassPayload payload)? handler,
  ) =>
      impl.setSharedPayloadHandlerImpl(handler);
}
