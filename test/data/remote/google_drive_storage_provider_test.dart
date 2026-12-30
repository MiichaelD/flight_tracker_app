import 'dart:convert';

import 'package:flight_tracker/core/data/airport_directory.dart';
import 'package:flight_tracker/data/remote/google_auth_helper.dart';
import 'package:flight_tracker/data/remote/google_drive_storage_provider.dart';
import 'package:flight_tracker/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _InMemoryAuthAdapter implements DriveAuthAdapter {
  GoogleAuthSession? session;
  int signOutCount = 0;

  @override
  Future<GoogleAuthSession?> trySilentAuth({String? webClientId}) async =>
      session;

  @override
  Future<GoogleAuthSession> requestInteractiveAuth({String? webClientId}) async {
    return session ??
        const GoogleAuthSession(
          accessToken: 'test-access-token',
          email: 'traveler@example.com',
        );
  }

  @override
  Future<void> signOut() async {
    signOutCount++;
    session = null;
  }
}

class _InMemoryTokenStore implements SecureTokenStore {
  final Map<String, String> _values = <String, String>{};

  @override
  Future<void> delete(String key) async => _values.remove(key);

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;
}

Flight _sampleFlight(String id) {
  final now = DateTime.utc(2026, 12, 29, 12, 0);
  return Flight(
    id: id,
    airlineCode: 'BA',
    flightNumber: '286',
    origin: AirportDirectory.resolve('SFO'),
    destination: AirportDirectory.resolve('LHR'),
    aircraft: const Aircraft(model: 'Airbus A350-1000'),
    schedule: FlightSchedule(
      scheduledDeparture: DateTime.utc(2026, 12, 30, 19, 30),
      scheduledArrival: DateTime.utc(2026, 12, 31, 5, 45),
    ),
    status: OperationalStatus.forPhase(FlightPhase.farOut, updatedAt: now),
    distanceMiles: 5367.0,
    createdAt: now,
    updatedAt: now,
    syncVersion: VectorTimestamp(
      modifiedAtUtc: now,
      deviceId: 'device-1',
      revision: 1,
    ),
  );
}

String _extractMultipartMediaJson(http.Request request) {
  final contentType = request.headers['content-type'] ?? '';
  final boundaryMatch = RegExp(r'boundary=([^;\s]+)').firstMatch(contentType);
  if (boundaryMatch == null) {
    return request.body;
  }
  final boundary = '--${boundaryMatch.group(1)!.replaceAll('"', '')}';
  final parts = request.body
      .split(boundary)
      .where((p) => p.trim().isNotEmpty && p.trim() != '--')
      .toList();
  // Part 0 is Drive file metadata; part 1 is the uploaded media payload.
  final mediaPart = parts.last;
  final sepIdx = mediaPart.indexOf('\r\n\r\n');
  final headers = sepIdx == -1 ? '' : mediaPart.substring(0, sepIdx).toLowerCase();
  final rawPayload =
      (sepIdx == -1 ? mediaPart : mediaPart.substring(sepIdx + 4)).trim();
  if (headers.contains('content-transfer-encoding: base64')) {
    return utf8.decode(base64Decode(rawPayload.replaceAll(RegExp(r'\s+'), '')));
  }
  return rawPayload;
}

void main() {
  test('GoogleDriveStorageProvider creates, downloads, updates, and deletes flighty_backup_v1.json in appDataFolder', () async {
    String? storedDriveJson;
    String? storedFileId;
    var createCalls = 0;
    var updateCalls = 0;
    var deleteCalls = 0;

    final mockHttp = MockClient((http.Request request) async {
      expect(request.headers['Authorization'], 'Bearer test-access-token');

      final path = request.url.path;
      // List files in appDataFolder
      if (request.method == 'GET' && path.endsWith('/drive/v3/files')) {
        expect(request.url.queryParameters['spaces'], 'appDataFolder');
        final files = storedFileId == null
            ? <Map<String, dynamic>>[]
            : <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': storedFileId,
                  'name': GoogleDriveStorageProvider.backupFileName,
                },
              ];
        return http.Response(
          jsonEncode(<String, dynamic>{'files': files}),
          200,
          headers: const <String, String>{'content-type': 'application/json'},
        );
      }

      // Download file media
      if (request.method == 'GET' &&
          path.contains('/drive/v3/files/') &&
          request.url.queryParameters['alt'] == 'media') {
        if (storedDriveJson == null) {
          return http.Response('{"error":{"code":404,"message":"Not found"}}', 404);
        }
        return http.Response(
          storedDriveJson!,
          200,
          headers: const <String, String>{'content-type': 'application/json'},
        );
      }

      // Create file in appDataFolder (multipart upload)
      if (request.method == 'POST' && path.endsWith('/drive/v3/files')) {
        createCalls++;
        final body = request.body;
        expect(body, contains('appDataFolder'));
        storedDriveJson = _extractMultipartMediaJson(request);
        storedFileId = 'drive-file-123';
        return http.Response(
          jsonEncode(<String, dynamic>{
            'id': storedFileId,
            'name': GoogleDriveStorageProvider.backupFileName,
          }),
          200,
          headers: const <String, String>{'content-type': 'application/json'},
        );
      }

      // Update existing file in appDataFolder
      if (request.method == 'PATCH' && path.contains('/drive/v3/files/')) {
        updateCalls++;
        storedDriveJson = _extractMultipartMediaJson(request);
        return http.Response(
          jsonEncode(<String, dynamic>{
            'id': storedFileId,
            'name': GoogleDriveStorageProvider.backupFileName,
          }),
          200,
          headers: const <String, String>{'content-type': 'application/json'},
        );
      }

      // Delete file from appDataFolder
      if (request.method == 'DELETE' && path.contains('/drive/v3/files/')) {
        deleteCalls++;
        storedFileId = null;
        storedDriveJson = null;
        return http.Response('', 204);
      }

      fail('Unexpected HTTP request: ${request.method} ${request.url}');
    });

    String? cachedIdInRepo;
    final auth = _InMemoryAuthAdapter();
    final tokenStore = _InMemoryTokenStore();

    final provider = GoogleDriveStorageProvider(
      authAdapter: auth,
      tokenStore: tokenStore,
      httpClient: mockHttp,
      deviceIdResolver: () async => 'device-1',
      cachedFileIdReader: () async => cachedIdInRepo,
      cachedFileIdWriter: (id) async => cachedIdInRepo = id,
    );
    addTearDown(provider.dispose);

    // Authenticate
    final ok = await provider.authenticate();
    expect(ok, isTrue);
    expect(provider.isAuthenticated, isTrue);
    expect(provider.signedInAccount, 'traveler@example.com');

    // Empty remote -> download returns empty list
    expect(await provider.downloadBackup(), isEmpty);

    // First upload -> creates file in appDataFolder
    final f1 = _sampleFlight('f-1');
    await provider.uploadBackup(<Flight>[f1]);
    expect(createCalls, 1);
    expect(updateCalls, 0);
    expect(cachedIdInRepo, 'drive-file-123');

    // Second upload -> patches existing file by cached ID
    final f2 = _sampleFlight('f-2');
    await provider.uploadBackup(<Flight>[f1, f2]);
    expect(createCalls, 1);
    expect(updateCalls, 1);

    // Download -> parses both flights losslessly
    final downloaded = await provider.downloadBackup();
    expect(downloaded.map((f) => f.id).toList(), <String>['f-1', 'f-2']);

    // Delete -> removes from appDataFolder and clears cached file ID
    await provider.deleteBackup();
    expect(deleteCalls, 1);
    expect(cachedIdInRepo, isNull);
    expect(await provider.downloadBackup(), isEmpty);

    // Sign out -> clears cached token & email
    await provider.signOut();
    expect(provider.isAuthenticated, isFalse);
    expect(provider.signedInAccount, isNull);
    expect(auth.signOutCount, 1);
  });
}
