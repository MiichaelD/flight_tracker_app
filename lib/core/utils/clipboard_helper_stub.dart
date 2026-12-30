import 'package:flutter/services.dart';

Future<bool> copyTextImpl(String text) async {
  try {
    await Clipboard.setData(ClipboardData(text: text))
        .timeout(const Duration(milliseconds: 800));
    return true;
  } catch (_) {
    return false;
  }
}
