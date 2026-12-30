import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;

import '../../domain/models/models.dart';
import '../../domain/repositories/storage_provider.dart';
import 'google_auth_helper.dart';

/// Exception thrown when Google Drive `appDataFolder` sync encounters an
/// authentication, network, or API failure.
class DriveSyncException implements Exception {
  const DriveSyncException(this.message, {this.isOffline = false});

  final String message;
  final bool isOffline;

  @override
  String toString() => 'DriveSyncException($message)';
}

/// Pluggable auth bridge used by [GoogleDriveStorageProvider] so unit tests
/// can inject deterministic credentials without touching Google Play Services.
abstract class DriveAuthAdapter {
  Future<GoogleAuthSession?> trySilentAuth({String? webClientId});
  Future<GoogleAuthSession> requestInteractiveAuth({String? webClientId});
  Future<void> signOut();
}

/// Default [DriveAuthAdapter] backed by [GoogleAuthHelper] (`google_sign_in` v7).
class GoogleSignInDriveAuthAdapter implements DriveAuthAdapter {
  const GoogleSignInDriveAuthAdapter();

  @override
  Future<GoogleAuthSession?> trySilentAuth({String? webClientId}) {
    return GoogleAuthHelper.trySilentDriveAuth(webClientId: webClientId);
  }

  @override
  Future<GoogleAuthSession> requestInteractiveAuth({String? webClientId}) {
    return GoogleAuthHelper.requestDriveAuth(webClientId: webClientId);
  }

  @override
  Future<void> signOut() => GoogleAuthHelper.signOut();
}

/// Minimal secure key-value store abstraction wrapping [FlutterSecureStorage].
abstract class SecureTokenStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecureTokenStore implements SecureTokenStore {
  FlutterSecureTokenStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (_) {
      // Ignore secure storage write failures in headless/unsupported test envs.
    }
  }

  @override
  Future<void> delete(String key) async {
    try {
      await _storage.delete(key: key);
    } catch (_) {
      // Ignore secure storage delete failures in headless/unsupported test envs.
    }
  }
}

/// HTTP client wrapper injecting an OAuth2 Bearer access token on every request.
class _BearerAuthHttpClient extends http.BaseClient {
  _BearerAuthHttpClient(this._accessToken, [http.Client? inner])
      : _inner = inner ?? http.Client(),
        _ownsInner = inner == null;

  final String _accessToken;
  final http.Client _inner;
  final bool _ownsInner;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers['Authorization'] = 'Bearer $_accessToken';
    return _inner.send(request);
  }

  @override
  void close() {
    if (_ownsInner) {
      _inner.close();
    }
  }
}

/// Google Drive `appDataFolder` implementation of [StorageProvider].
///
/// Stores a single versioned JSON payload (`flighty_backup_v1.json`) inside the
/// hidden, app-scoped `appDataFolder` container using the `drive.appdata` OAuth
/// scope, keeping all regular user Google Drive files completely untouched.
class GoogleDriveStorageProvider implements StorageProvider {
  GoogleDriveStorageProvider({
    DriveAuthAdapter? authAdapter,
    SecureTokenStore? tokenStore,
    http.Client? httpClient,
    this._deviceIdResolver,
    this._cachedFileIdReader,
    this._cachedFileIdWriter,
    DateTime Function()? clock,
  })  : _authAdapter = authAdapter ?? const GoogleSignInDriveAuthAdapter(),
        _tokenStore = tokenStore ?? FlutterSecureTokenStore(),
        _injectedHttpClient = httpClient,
        _clock = clock ?? (() => DateTime.now().toUtc());

  static const String appDataScope = GoogleAuthHelper.driveAppDataScope;
  static const String backupFileName = FlightBackupPayload.defaultFileName;
  static const String _tokenStoreKey = 'gdrive_appdata_access_token';
  static const String _emailStoreKey = 'gdrive_appdata_account_email';

  final DriveAuthAdapter _authAdapter;
  final SecureTokenStore _tokenStore;
  final http.Client? _injectedHttpClient;
  final Future<String> Function()? _deviceIdResolver;
  final Future<String?> Function()? _cachedFileIdReader;
  final Future<void> Function(String? fileId)? _cachedFileIdWriter;
  final DateTime Function() _clock;

  final StreamController<SyncStatus> _statusController =
      StreamController<SyncStatus>.broadcast();

  String? _accessToken;
  String? _signedInEmail;
  String? _webClientId;
  String? _cachedFileId;
  SyncStatus _currentStatus = const SyncStatus.idle();

  @override
  bool get isAuthenticated =>
      _accessToken != null && _accessToken!.isNotEmpty;

  @override
  String? get signedInAccount => _signedInEmail;

  @override
  Stream<SyncStatus> get syncStateStream => _statusController.stream;

  @override
  void configure({String? webClientId}) {
    final trimmed = webClientId?.trim();
    _webClientId = (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  void _emit(SyncStatus status) {
    _currentStatus = status;
    if (!_statusController.isClosed) {
      _statusController.add(status);
    }
  }

  @override
  Future<void> initialize() async {
    _cachedFileId = await _cachedFileIdReader?.call();
    _signedInEmail = await _tokenStore.read(_emailStoreKey);
    final cachedToken = await _tokenStore.read(_tokenStoreKey);
    if (cachedToken != null && cachedToken.isNotEmpty) {
      _accessToken = cachedToken;
    }

    // Attempt silent sign-in to refresh the short-lived token without UI prompts.
    final silent = await _authAdapter.trySilentAuth(webClientId: _webClientId);
    if (silent != null) {
      await _storeSession(silent);
    }
  }

  @override
  Future<bool> authenticate() async {
    _emit(_currentStatus.copyWith(state: SyncState.authenticating));
    try {
      final session =
          await _authAdapter.requestInteractiveAuth(webClientId: _webClientId);
      await _storeSession(session);
      _emit(_currentStatus.copyWith(state: SyncState.idle, errorMessage: null));
      return true;
    } catch (e) {
      _emit(
        SyncStatus(
          state: SyncState.error,
          lastSyncedAt: _currentStatus.lastSyncedAt,
          errorMessage: _friendlyError(e),
        ),
      );
      rethrow;
    }
  }

  Future<void> _storeSession(GoogleAuthSession session) async {
    _accessToken = session.accessToken;
    await _tokenStore.write(_tokenStoreKey, session.accessToken);
    if (session.email != null && session.email!.isNotEmpty) {
      _signedInEmail = session.email;
      await _tokenStore.write(_emailStoreKey, session.email!);
    }
  }

  Future<T> _withDriveApi<T>(
    Future<T> Function(drive.DriveApi api) operation,
  ) async {
    var token = _accessToken;
    if (token == null || token.isEmpty) {
      final silent =
          await _authAdapter.trySilentAuth(webClientId: _webClientId);
      if (silent != null) {
        await _storeSession(silent);
        token = silent.accessToken;
      }
    }
    if (token == null || token.isEmpty) {
      throw const DriveSyncException(
        'Not signed in to Google Drive. Tap Sign In to authorize backup sync.',
      );
    }

    try {
      return await _runWithToken(token, operation);
    } on drive.DetailedApiRequestError catch (e) {
      if (e.status == 401) {
        // Token expired — try a single silent refresh and retry once.
        _accessToken = null;
        await _tokenStore.delete(_tokenStoreKey);
        final refreshed =
            await _authAdapter.trySilentAuth(webClientId: _webClientId);
        if (refreshed != null) {
          await _storeSession(refreshed);
          return _runWithToken(refreshed.accessToken, operation);
        }
        throw const DriveSyncException(
          'Google Drive session expired. Please sign in again.',
        );
      }
      throw DriveSyncException(
        'Google Drive API error (${e.status}): ${e.message ?? 'Request failed'}',
      );
    } on http.ClientException catch (e) {
      throw DriveSyncException(
        'Offline or unable to reach Google Drive: ${e.message}',
        isOffline: true,
      );
    } catch (e) {
      if (e is DriveSyncException) rethrow;
      final lower = e.toString().toLowerCase();
      final offline = lower.contains('socketexception') ||
          lower.contains('failed host lookup') ||
          lower.contains('network');
      throw DriveSyncException(_friendlyError(e), isOffline: offline);
    }
  }

  Future<T> _runWithToken<T>(
    String token,
    Future<T> Function(drive.DriveApi api) operation,
  ) async {
    final client = _BearerAuthHttpClient(token, _injectedHttpClient);
    try {
      final api = drive.DriveApi(client);
      return await operation(api);
    } finally {
      client.close();
    }
  }

  Future<List<drive.File>> _listBackupFiles(drive.DriveApi api) async {
    final result = await api.files.list(
      spaces: 'appDataFolder',
      q: "name = '$backupFileName' and trashed = false",
      orderBy: 'modifiedTime desc',
      pageSize: 10,
      $fields: 'files(id, name, modifiedTime)',
    );
    return result.files ?? const <drive.File>[];
  }

  Future<void> _setCachedFileId(String? fileId) async {
    _cachedFileId = fileId;
    await _cachedFileIdWriter?.call(fileId);
  }

  @override
  Future<List<FlightRecord>> downloadBackup() async {
    _emit(_currentStatus.copyWith(state: SyncState.syncing));
    return _withDriveApi((api) async {
      var fileId = _cachedFileId ?? await _cachedFileIdReader?.call();
      if (fileId == null || fileId.isEmpty) {
        final files = await _listBackupFiles(api);
        if (files.isEmpty || files.first.id == null) {
          return const <FlightRecord>[];
        }
        fileId = files.first.id!;
        await _setCachedFileId(fileId);
      }

      Object response;
      try {
        response = await api.files.get(
          fileId,
          downloadOptions: drive.DownloadOptions.fullMedia,
        );
      } on drive.DetailedApiRequestError catch (e) {
        if (e.status == 404) {
          // Cached file was deleted remotely (e.g. from Drive Manage Apps).
          await _setCachedFileId(null);
          final files = await _listBackupFiles(api);
          if (files.isEmpty || files.first.id == null) {
            return const <FlightRecord>[];
          }
          fileId = files.first.id!;
          await _setCachedFileId(fileId);
          response = await api.files.get(
            fileId,
            downloadOptions: drive.DownloadOptions.fullMedia,
          );
        } else {
          rethrow;
        }
      }

      if (response is! drive.Media) {
        return const <FlightRecord>[];
      }

      final bytes = <int>[];
      await for (final chunk in response.stream) {
        bytes.addAll(chunk);
      }
      if (bytes.isEmpty) {
        return const <FlightRecord>[];
      }

      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map<String, dynamic>) {
        throw const DriveSyncException(
          'Remote Google Drive backup file is malformed.',
        );
      }
      final payload = FlightBackupPayload.fromJson(decoded);
      return payload.flights;
    });
  }

  @override
  Future<void> uploadBackup(List<FlightRecord> flights) async {
    _emit(_currentStatus.copyWith(state: SyncState.syncing));
    await _withDriveApi((api) async {
      final deviceId = (await _deviceIdResolver?.call()) ?? 'unknown-device';
      final payload = FlightBackupPayload(
        exportedAt: _clock(),
        deviceId: deviceId,
        flights: flights,
      );
      final encoded = Uint8List.fromList(utf8.encode(jsonEncode(payload.toJson())));

      drive.Media buildMedia() => drive.Media(
            Stream<List<int>>.value(encoded),
            encoded.length,
            contentType: 'application/json',
          );

      var fileId = _cachedFileId ?? await _cachedFileIdReader?.call();
      if (fileId == null || fileId.isEmpty) {
        final existing = await _listBackupFiles(api);
        if (existing.isNotEmpty && existing.first.id != null) {
          fileId = existing.first.id;
        }
      }

      if (fileId != null && fileId.isNotEmpty) {
        try {
          final updated = await api.files.update(
            drive.File()..name = backupFileName,
            fileId,
            uploadMedia: buildMedia(),
          );
          await _setCachedFileId(updated.id ?? fileId);
        } on drive.DetailedApiRequestError catch (e) {
          if (e.status != 404) rethrow;
          await _setCachedFileId(null);
          final created = await api.files.create(
            drive.File()
              ..name = backupFileName
              ..parents = <String>['appDataFolder'],
            uploadMedia: buildMedia(),
          );
          await _setCachedFileId(created.id);
        }
      } else {
        final created = await api.files.create(
          drive.File()
            ..name = backupFileName
            ..parents = <String>['appDataFolder'],
          uploadMedia: buildMedia(),
        );
        await _setCachedFileId(created.id);
      }

      _emit(
        SyncStatus(
          state: SyncState.synced,
          lastSyncedAt: _clock(),
          syncedRecordCount: flights.where((f) => !f.isDeleted).length,
        ),
      );
    });
  }

  @override
  Future<void> deleteBackup() async {
    _emit(_currentStatus.copyWith(state: SyncState.syncing));
    await _withDriveApi((api) async {
      final files = await _listBackupFiles(api);
      final idsToDelete = <String>{
        for (final f in files)
          if (f.id != null && f.id!.isNotEmpty) f.id!,
        if (_cachedFileId != null && _cachedFileId!.isNotEmpty) _cachedFileId!,
      };

      for (final id in idsToDelete) {
        try {
          await api.files.delete(id);
        } on drive.DetailedApiRequestError catch (e) {
          if (e.status != 404) rethrow;
        }
      }
      await _setCachedFileId(null);
      _emit(const SyncStatus.idle());
    });
  }

  @override
  Future<void> signOut() async {
    await _authAdapter.signOut();
    _accessToken = null;
    _signedInEmail = null;
    await _tokenStore.delete(_tokenStoreKey);
    await _tokenStore.delete(_emailStoreKey);
    _emit(const SyncStatus.idle());
  }

  void dispose() {
    _statusController.close();
  }

  String _friendlyError(Object e) {
    if (e is DriveSyncException) return e.message;
    if (e is StateError) return e.message;
    final raw = e.toString();
    return raw.startsWith('Exception: ') ? raw.substring(11) : raw;
  }
}
