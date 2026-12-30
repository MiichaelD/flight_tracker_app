import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;

/// On Web, `navigator.clipboard.writeText` is disabled in non-HTTPS contexts
/// (e.g. plain `http://` over Tailscale). Try the standard API when in a secure
/// context, and fall back to a hidden DOM `<textarea>` + `execCommand('copy')`
/// which works synchronously inside user gestures even on plain HTTP.
Future<bool> copyTextImpl(String text) async {
  if (web.window.isSecureContext) {
    try {
      await Clipboard.setData(ClipboardData(text: text))
          .timeout(const Duration(milliseconds: 800));
      return true;
    } catch (_) {
      // Fall through to legacy execCommand copy below.
    }
  }

  return _copyViaDomTextArea(text);
}

bool _copyViaDomTextArea(String text) {
  final body = web.document.body;
  if (body == null) return false;

  final textArea =
      web.document.createElement('textarea') as web.HTMLTextAreaElement;
  textArea.value = text;
  textArea.setAttribute('readonly', '');
  textArea.style
    ..position = 'fixed'
    ..top = '-9999px'
    ..left = '-9999px'
    ..opacity = '0';

  body.append(textArea);
  try {
    textArea.focus();
    textArea.select();
    textArea.setSelectionRange(0, text.length);
    return web.document.execCommand('copy');
  } catch (_) {
    return false;
  } finally {
    textArea.remove();
  }
}
