import 'package:web/web.dart' as web;

import 'wallet_launcher.dart';

Future<bool> openWalletImpl() async {
  try {
    final opened = web.window.open(
      WalletLauncher.googleWalletWebUrl,
      '_blank',
      'noopener,noreferrer',
    );
    return opened != null;
  } catch (_) {
    return false;
  }
}

Future<SharedBoardingPassPayload?> takePendingSharedPayloadImpl() async => null;

void setSharedPayloadHandlerImpl(
  void Function(SharedBoardingPassPayload payload)? handler,
) {
  // Share-sheet intents are handled natively on Android.
}
