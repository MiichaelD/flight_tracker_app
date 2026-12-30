import 'clipboard_helper_stub.dart'
    if (dart.library.js_interop) 'clipboard_helper_web.dart' as impl;

/// Cross-platform clipboard helper with an HTTP-safe DOM `<textarea>` fallback
/// on Web (where browsers restrict `navigator.clipboard.writeText` on plain
/// `http://` Tailscale/LAN origins).
abstract final class ClipboardHelper {
  /// Attempts to copy [text] to the system clipboard.
  /// Returns `true` if copy succeeded, or `false` if blocked by the host.
  static Future<bool> copyText(String text) => impl.copyTextImpl(text);
}
