import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// OAuth2 session snapshot returned by [GoogleAuthHelper].
class GoogleAuthSession {
  const GoogleAuthSession({
    required this.accessToken,
    this.email,
  });

  final String accessToken;
  final String? email;
}

/// Thin OAuth2 helper wrapping `google_sign_in` v7 for:
/// 1. Reading private Google Docs (`documents.readonly`).
/// 2. Syncing flight backups to the hidden Google Drive `appDataFolder`
///    (`drive.appdata`).
class GoogleAuthHelper {
  GoogleAuthHelper._();

  static const String docsReadOnlyScope =
      'https://www.googleapis.com/auth/documents.readonly';

  static const String driveAppDataScope =
      'https://www.googleapis.com/auth/drive.appdata';

  /// Optional build-time Web OAuth Client ID supplied via:
  /// `--dart-define=GOOGLE_WEB_CLIENT_ID=<your-client-id>.apps.googleusercontent.com`
  static const String envWebClientId =
      String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

  static bool _initialized = false;
  static String? _initializedClientId;

  static String? resolveWebClientId({String? webClientId}) {
    if (webClientId != null && webClientId.trim().isNotEmpty) {
      return webClientId.trim();
    }
    return envWebClientId.isNotEmpty ? envWebClientId : null;
  }

  static Future<void> _ensureInitialized({String? webClientId}) async {
    final effectiveClientId = resolveWebClientId(webClientId: webClientId);

    if (kIsWeb && effectiveClientId == null) {
      throw StateError(
        'Google Sign-In on Web requires a Google Cloud OAuth Web Client ID '
        '(pass --dart-define=GOOGLE_WEB_CLIENT_ID=... or enter it in Cloud Sync settings). '
        'Note: Google OAuth on Web also requires https:// (e.g. via `tailscale serve`) or http://localhost.',
      );
    }

    if (!_initialized || _initializedClientId != effectiveClientId) {
      await GoogleSignIn.instance.initialize(clientId: effectiveClientId);
      _initialized = true;
      _initializedClientId = effectiveClientId;
    }
  }

  /// Prompts the user to sign in and authorize Google Docs read-only access,
  /// returning a short-lived OAuth2 Bearer access token.
  static Future<String> requestDocsAccessToken({String? webClientId}) async {
    await _ensureInitialized(webClientId: webClientId);

    final authorization = await GoogleSignIn.instance.authorizationClient
        .authorizeScopes(const <String>[docsReadOnlyScope]);
    return authorization.accessToken;
  }

  /// Attempts silent Google Sign-In and silent `drive.appdata` authorization
  /// without displaying any interactive UI. Returns `null` if no session or
  /// granted scope is available.
  static Future<GoogleAuthSession?> trySilentDriveAuth({
    String? webClientId,
  }) async {
    if (kIsWeb && resolveWebClientId(webClientId: webClientId) == null) {
      return null;
    }
    try {
      await _ensureInitialized(webClientId: webClientId);
      final future = GoogleSignIn.instance.attemptLightweightAuthentication();
      final account = future == null ? null : await future;

      final authClient =
          account?.authorizationClient ?? GoogleSignIn.instance.authorizationClient;
      final authorization = await authClient.authorizationForScopes(
        const <String>[driveAppDataScope],
      );
      if (authorization == null || authorization.accessToken.isEmpty) {
        return null;
      }
      return GoogleAuthSession(
        accessToken: authorization.accessToken,
        email: account?.email,
      );
    } catch (_) {
      return null;
    }
  }

  /// Requests interactive Google Sign-In and `drive.appdata` scope consent.
  static Future<GoogleAuthSession> requestDriveAuth({
    String? webClientId,
  }) async {
    await _ensureInitialized(webClientId: webClientId);

    GoogleSignInAccount? account;
    final lightweight = GoogleSignIn.instance.attemptLightweightAuthentication();
    if (lightweight != null) {
      try {
        account = await lightweight;
      } catch (_) {
        account = null;
      }
    }

    if (account == null && GoogleSignIn.instance.supportsAuthenticate()) {
      account = await GoogleSignIn.instance.authenticate(
        scopeHint: const <String>[driveAppDataScope],
      );
    }

    final authClient =
        account?.authorizationClient ?? GoogleSignIn.instance.authorizationClient;
    final existing = await authClient.authorizationForScopes(
      const <String>[driveAppDataScope],
    );
    final authorization = existing ??
        await authClient.authorizeScopes(
          const <String>[driveAppDataScope],
        );

    return GoogleAuthSession(
      accessToken: authorization.accessToken,
      email: account?.email,
    );
  }

  /// Signs out of the current Google Sign-In session safely.
  static Future<void> signOut() async {
    if (!_initialized) return;
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Ignore sign-out errors when no session is active or on headless tests.
    }
  }
}
