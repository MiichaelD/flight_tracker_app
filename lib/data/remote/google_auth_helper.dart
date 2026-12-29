import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Thin OAuth2 helper wrapping `google_sign_in` v7 for reading private Google
/// Docs (`documents.readonly`) and preparing for Phase 3 Drive `appDataFolder`.
class GoogleAuthHelper {
  GoogleAuthHelper._();

  static const String docsReadOnlyScope =
      'https://www.googleapis.com/auth/documents.readonly';

  /// Optional build-time Web OAuth Client ID supplied via:
  /// `--dart-define=GOOGLE_WEB_CLIENT_ID=<your-client-id>.apps.googleusercontent.com`
  static const String envWebClientId =
      String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

  static bool _initialized = false;

  /// Prompts the user to sign in and authorize Google Docs read-only access,
  /// returning a short-lived OAuth2 Bearer access token.
  static Future<String> requestDocsAccessToken({String? webClientId}) async {
    final effectiveClientId = (webClientId != null && webClientId.trim().isNotEmpty)
        ? webClientId.trim()
        : (envWebClientId.isNotEmpty ? envWebClientId : null);

    if (kIsWeb && effectiveClientId == null) {
      throw StateError(
        'Google Sign-In on Web requires a Google Cloud OAuth Web Client ID '
        '(pass --dart-define=GOOGLE_WEB_CLIENT_ID=... or enter it in Advanced Auth). '
        'Note: Google OAuth on Web also requires https:// (e.g. via `tailscale serve`) or http://localhost.',
      );
    }

    if (!_initialized) {
      await GoogleSignIn.instance.initialize(clientId: effectiveClientId);
      _initialized = true;
    }

    final authorization = await GoogleSignIn.instance.authorizationClient
        .authorizeScopes(const <String>[docsReadOnlyScope]);
    return authorization.accessToken;
  }
}
