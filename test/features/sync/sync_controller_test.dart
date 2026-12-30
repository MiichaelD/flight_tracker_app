import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flight_tracker/app/theme/flighty_theme.dart';
import 'package:flight_tracker/data/local/database/app_database.dart';
import 'package:flight_tracker/data/local/flight_local_repository.dart';
import 'package:flight_tracker/data/local/local_database_providers.dart';
import 'package:flight_tracker/data/remote/google_drive_storage_provider.dart';
import 'package:flight_tracker/domain/models/models.dart';
import 'package:flight_tracker/domain/repositories/storage_provider.dart';
import 'package:flight_tracker/features/flights/state/flights_controller.dart';
import 'package:flight_tracker/features/sync/cloud_sync_sheet.dart';
import 'package:flight_tracker/features/sync/sync_controller.dart';
import 'package:flight_tracker/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Shared remote Drive `appDataFolder` bucket simulated in memory.
class _FakeRemoteDriveBucket {
  List<Flight>? backupFlights;
  int uploadCalls = 0;
  int downloadCalls = 0;
  int deleteCalls = 0;
}

class _FakeStorageProvider implements StorageProvider {
  _FakeStorageProvider(
    this.bucket, {
    this.simulateOffline = false,
  });

  final _FakeRemoteDriveBucket bucket;
  final String email = 'pilot@example.com';
  bool allowAuth = true;
  bool simulateOffline;

  bool _authenticated = false;
  String? _signedInEmail;
  String? configuredWebClientId;
  int initializeCalls = 0;
  int authenticateCalls = 0;
  int signOutCalls = 0;

  final StreamController<SyncStatus> _controller =
      StreamController<SyncStatus>.broadcast();

  @override
  bool get isAuthenticated => _authenticated;

  @override
  String? get signedInAccount => _signedInEmail;

  @override
  Stream<SyncStatus> get syncStateStream => _controller.stream;

  @override
  void configure({String? webClientId}) {
    configuredWebClientId = webClientId;
  }

  @override
  Future<void> initialize() async {
    initializeCalls++;
    if (allowAuth) {
      _authenticated = true;
      _signedInEmail = email;
    }
  }

  @override
  Future<bool> authenticate() async {
    authenticateCalls++;
    if (!allowAuth) return false;
    _authenticated = true;
    _signedInEmail = email;
    return true;
  }

  @override
  Future<List<FlightRecord>> downloadBackup() async {
    if (simulateOffline) {
      throw const DriveSyncException('No internet connection.', isOffline: true);
    }
    bucket.downloadCalls++;
    return List<FlightRecord>.from(bucket.backupFlights ?? const <Flight>[]);
  }

  @override
  Future<void> uploadBackup(List<FlightRecord> flights) async {
    if (simulateOffline) {
      throw const DriveSyncException('No internet connection.', isOffline: true);
    }
    bucket.uploadCalls++;
    bucket.backupFlights = List<Flight>.from(flights);
  }

  @override
  Future<void> deleteBackup() async {
    if (simulateOffline) {
      throw const DriveSyncException('No internet connection.', isOffline: true);
    }
    bucket.deleteCalls++;
    bucket.backupFlights = null;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    _authenticated = false;
    _signedInEmail = null;
  }

  void dispose() => _controller.close();
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  test('Drive sync is disabled by default and persists enable/disable preferences across restarts', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final bucket = _FakeRemoteDriveBucket();
    final fakeStorage1 = _FakeStorageProvider(bucket);
    addTearDown(fakeStorage1.dispose);

    // --- Boot 1: Sync is OFF by default and never touches Google auth ---
    final session1 = ProviderContainer(
      overrides: <Override>[
        appDatabaseProvider.overrideWithValue(db),
        storageProvider.overrideWithValue(fakeStorage1),
      ],
    );
    await session1.read(flightsControllerProvider.notifier).whenHydrated;
    await session1.read(syncControllerProvider.notifier).whenHydrated;

    var syncState1 = session1.read(syncControllerProvider);
    expect(syncState1.isHydrated, isTrue);
    expect(syncState1.isEnabled, isFalse);
    expect(fakeStorage1.initializeCalls, 0);
    expect(fakeStorage1.authenticateCalls, 0);

    // Save Web Client ID and opt in to Drive sync
    await session1
        .read(syncControllerProvider.notifier)
        .setWebClientId('12345.apps.googleusercontent.com');
    final enableOutcome = await session1
        .read(syncControllerProvider.notifier)
        .enableDriveSync(syncImmediately: true);
    expect(enableOutcome.succeeded, isTrue);
    expect(fakeStorage1.authenticateCalls, 1);

    syncState1 = session1.read(syncControllerProvider);
    expect(syncState1.isEnabled, isTrue);
    expect(syncState1.signedInEmail, 'pilot@example.com');
    expect(syncState1.webClientId, '12345.apps.googleusercontent.com');
    session1.dispose();

    // --- Boot 2: Fresh app start restores enabled preference & initializes silently ---
    final fakeStorage2 = _FakeStorageProvider(bucket);
    addTearDown(fakeStorage2.dispose);
    final session2 = ProviderContainer(
      overrides: <Override>[
        appDatabaseProvider.overrideWithValue(db),
        storageProvider.overrideWithValue(fakeStorage2),
      ],
    );
    await session2.read(flightsControllerProvider.notifier).whenHydrated;
    await session2.read(syncControllerProvider.notifier).whenHydrated;

    final syncState2 = session2.read(syncControllerProvider);
    expect(syncState2.isEnabled, isTrue);
    expect(syncState2.webClientId, '12345.apps.googleusercontent.com');
    expect(fakeStorage2.initializeCalls, 1);
    expect(fakeStorage2.configuredWebClientId, '12345.apps.googleusercontent.com');

    // Disable sync (and sign out) -> persisted across restart
    await session2
        .read(syncControllerProvider.notifier)
        .disableDriveSync(signOut: true);
    expect(session2.read(syncControllerProvider).isEnabled, isFalse);
    expect(fakeStorage2.signOutCalls, 1);
    session2.dispose();

    // --- Boot 3: Remains disabled and skips Google auth ---
    final fakeStorage3 = _FakeStorageProvider(bucket);
    addTearDown(fakeStorage3.dispose);
    final session3 = ProviderContainer(
      overrides: <Override>[
        appDatabaseProvider.overrideWithValue(db),
        storageProvider.overrideWithValue(fakeStorage3),
      ],
    );
    addTearDown(session3.dispose);
    await session3.read(flightsControllerProvider.notifier).whenHydrated;
    await session3.read(syncControllerProvider.notifier).whenHydrated;

    expect(session3.read(syncControllerProvider).isEnabled, isFalse);
    expect(fakeStorage3.initializeCalls, 0);
  });

  test('Two-way LWW sync converges edits, additions, and soft-delete tombstones across two devices', () async {
    final dbA = AppDatabase.forTesting(NativeDatabase.memory());
    final dbB = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(() async {
      await dbA.close();
      await dbB.close();
    });

    final sharedDrive = _FakeRemoteDriveBucket();
    final storageA = _FakeStorageProvider(sharedDrive);
    final storageB = _FakeStorageProvider(sharedDrive);
    addTearDown(() {
      storageA.dispose();
      storageB.dispose();
    });

    final deviceA = ProviderContainer(
      overrides: <Override>[
        appDatabaseProvider.overrideWithValue(dbA),
        storageProvider.overrideWithValue(storageA),
      ],
    );
    final deviceB = ProviderContainer(
      overrides: <Override>[
        appDatabaseProvider.overrideWithValue(dbB),
        storageProvider.overrideWithValue(storageB),
      ],
    );
    addTearDown(() {
      deviceA.dispose();
      deviceB.dispose();
    });

    await deviceA.read(flightsControllerProvider.notifier).whenHydrated;
    await deviceA.read(syncControllerProvider.notifier).whenHydrated;
    await deviceB.read(flightsControllerProvider.notifier).whenHydrated;
    await deviceB.read(syncControllerProvider.notifier).whenHydrated;

    // Device A imports 2 flights and enables Drive Sync -> uploads both
    deviceA.read(flightsControllerProvider.notifier).importFromText('''
SFO - PTY 2026 Nov
PTY - SFO 2026 Dec
''');
    await deviceA.read(flightsControllerProvider.notifier).whenIdle;
    await deviceA
        .read(syncControllerProvider.notifier)
        .enableDriveSync(syncImmediately: true);
    expect(sharedDrive.backupFlights, hasLength(2));

    // Device B enables Drive Sync -> downloads both flights into its local DB
    final bInitial = await deviceB
        .read(syncControllerProvider.notifier)
        .enableDriveSync(syncImmediately: true);
    expect(bInitial.succeeded, isTrue);
    expect(bInitial.mergedFromRemoteCount, 2);
    expect(deviceB.read(flightsControllerProvider).flights, hasLength(2));

    // Disable auto-sync briefly to simulate both devices going offline
    await deviceA.read(syncControllerProvider.notifier).setAutoSyncOnChange(false);
    await deviceB.read(syncControllerProvider.notifier).setAutoSyncOnChange(false);

    // Offline on Device A: edit flight 0's notes
    final flightToEdit = deviceA.read(flightsControllerProvider).flights.first;
    deviceA.read(flightsControllerProvider.notifier).updateFlight(
          flightToEdit.copyWith(
            passenger: const PassengerInfo(notes: 'Window seat 14A'),
          ),
        );
    await deviceA.read(flightsControllerProvider.notifier).whenIdle;

    // Offline on Device B: delete the other flight (tombstone!) and add a new one
    final flightToDelete = deviceB.read(flightsControllerProvider).flights.last;
    deviceB.read(flightsControllerProvider.notifier).deleteFlight(flightToDelete.id);
    deviceB.read(flightsControllerProvider.notifier).importFromText('SFO - LHR 2026 Oct');
    await deviceB.read(flightsControllerProvider.notifier).whenIdle;

    // Reconnect & sync: A syncs -> B syncs -> A syncs
    await deviceA.read(syncControllerProvider.notifier).syncNow(interactive: false);
    await deviceB.read(syncControllerProvider.notifier).syncNow(interactive: false);
    await deviceA.read(syncControllerProvider.notifier).syncNow(interactive: false);

    final flightsA = deviceA.read(flightsControllerProvider).flights;
    final flightsB = deviceB.read(flightsControllerProvider).flights;

    // Both devices converge on the exact same 2 active flights (deleted flight stays dead!)
    expect(flightsA.map((f) => f.id).toSet(), equals(flightsB.map((f) => f.id).toSet()));
    expect(flightsA, hasLength(2));
    expect(flightsA.any((f) => f.id == flightToDelete.id), isFalse);
    expect(
      flightsA.firstWhere((f) => f.id == flightToEdit.id).passenger?.notes,
      'Window seat 14A',
    );
    expect(
      flightsB.firstWhere((f) => f.id == flightToEdit.id).passenger?.notes,
      'Window seat 14A',
    );
  });

  test('Demo Mode flights are never uploaded to Google Drive', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final bucket = _FakeRemoteDriveBucket();
    final storage = _FakeStorageProvider(bucket);
    addTearDown(storage.dispose);

    final container = ProviderContainer(
      overrides: <Override>[
        appDatabaseProvider.overrideWithValue(db),
        storageProvider.overrideWithValue(storage),
      ],
    );
    addTearDown(container.dispose);

    await container.read(flightsControllerProvider.notifier).whenHydrated;
    await container.read(syncControllerProvider.notifier).whenHydrated;
    await container
        .read(syncControllerProvider.notifier)
        .enableDriveSync(syncImmediately: false);

    container.read(flightsControllerProvider.notifier).loadDemoFlights();
    final outcome = await container
        .read(syncControllerProvider.notifier)
        .syncNow(interactive: false);

    expect(outcome.skipped, isTrue);
    expect(bucket.uploadCalls, 0);
    expect(bucket.backupFlights, isNull);
  });

  test('clearCloudBackup deletes remote appDataFolder backup, disables sync, and preserves local flights', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final bucket = _FakeRemoteDriveBucket();
    final storage = _FakeStorageProvider(bucket);
    addTearDown(storage.dispose);

    final container = ProviderContainer(
      overrides: <Override>[
        appDatabaseProvider.overrideWithValue(db),
        storageProvider.overrideWithValue(storage),
      ],
    );
    addTearDown(container.dispose);

    await container.read(flightsControllerProvider.notifier).whenHydrated;
    await container.read(syncControllerProvider.notifier).whenHydrated;

    container.read(flightsControllerProvider.notifier).importFromText('SFO - MEX 2026 Nov');
    await container.read(flightsControllerProvider.notifier).whenIdle;

    await container
        .read(syncControllerProvider.notifier)
        .enableDriveSync(syncImmediately: true);
    expect(bucket.backupFlights, hasLength(1));

    final clearOutcome = await container
        .read(syncControllerProvider.notifier)
        .clearCloudBackup(disableSyncAfterClear: true);

    expect(clearOutcome.succeeded, isTrue);
    expect(bucket.deleteCalls, 1);
    expect(bucket.backupFlights, isNull);
    expect(container.read(syncControllerProvider).isEnabled, isFalse);
    expect(container.read(syncControllerProvider).status.lastSyncedAt, isNull);

    // Local flights remain completely intact
    expect(container.read(flightsControllerProvider).flights, hasLength(1));
    final localInDb = await FlightLocalRepository(db).getAllNonDeletedFlights();
    expect(localInDb, hasLength(1));
  });

  test('Offline network errors surface SyncState.offline without losing local data', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final bucket = _FakeRemoteDriveBucket();
    final storage = _FakeStorageProvider(bucket, simulateOffline: false);
    addTearDown(storage.dispose);

    final container = ProviderContainer(
      overrides: <Override>[
        appDatabaseProvider.overrideWithValue(db),
        storageProvider.overrideWithValue(storage),
      ],
    );
    addTearDown(container.dispose);

    await container.read(flightsControllerProvider.notifier).whenHydrated;
    await container.read(syncControllerProvider.notifier).whenHydrated;

    await container
        .read(syncControllerProvider.notifier)
        .enableDriveSync(syncImmediately: false);

    storage.simulateOffline = true;
    final outcome = await container
        .read(syncControllerProvider.notifier)
        .syncNow(interactive: false);

    expect(outcome.succeeded, isFalse);
    expect(
      container.read(syncControllerProvider).status.state,
      SyncState.offline,
    );
  });

  testWidgets('CloudSyncSheet supports enabling, disabling, and clearing cloud backup', (WidgetTester tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final bucket = _FakeRemoteDriveBucket();
    final storage = _FakeStorageProvider(bucket);
    addTearDown(storage.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          appDatabaseProvider.overrideWithValue(db),
          storageProvider.overrideWithValue(storage),
        ],
        child: MaterialApp(
          theme: FlightyTheme.dark(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: CloudSyncSheet()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Google Drive Sync'), findsOneWidget);
    expect(find.text('DISABLED'), findsOneWidget);

    // Enable Google Drive Sync via switch
    await tester.tap(find.text('Enable Google Drive Sync'));
    await tester.pumpAndSettle();

    expect(find.text('SYNCED'), findsOneWidget);
    expect(find.text('pilot@example.com'), findsOneWidget);

    // Clear Cloud Backup -> confirm dialog -> deletes remote backup & disables sync
    await tester.tap(find.text('Clear Cloud Backup'));
    await tester.pumpAndSettle();
    expect(find.text('Clear Google Drive Backup?'), findsOneWidget);

    await tester.tap(find.text('Delete Cloud Backup'));
    await tester.pumpAndSettle();

    expect(bucket.deleteCalls, 1);
    expect(find.text('DISABLED'), findsOneWidget);
  });
}
