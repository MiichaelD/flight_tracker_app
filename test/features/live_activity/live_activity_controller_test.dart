import 'package:drift/native.dart';
import 'package:flight_tracker/app/theme/flighty_theme.dart';
import 'package:flight_tracker/data/local/database/app_database.dart';
import 'package:flight_tracker/data/local/local_database_providers.dart';
import 'package:flight_tracker/domain/models/operational_status.dart';
import 'package:flight_tracker/features/flights/state/flights_controller.dart';
import 'package:flight_tracker/features/live_activity/live_activity_sheet.dart';
import 'package:flight_tracker/features/live_activity/live_flight_activity_controller.dart';
import 'package:flight_tracker/features/live_activity/live_flight_activity_payload.dart';
import 'package:flight_tracker/features/live_activity/live_flight_activity_service.dart';
import 'package:flight_tracker/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeLiveActivityBridge implements LiveFlightActivityBridge {
  _FakeLiveActivityBridge({this.supported = true});

  bool supported;
  int permissionRequests = 0;
  int stopCalls = 0;
  final List<LiveFlightActivityPayload> pushedPayloads =
      <LiveFlightActivityPayload>[];

  @override
  Future<bool> isSupported() async => supported;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<bool> startOrUpdate(LiveFlightActivityPayload payload) async {
    pushedPayloads.add(payload);
    return true;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }
}

void main() {
  test('LiveActivityController persists opt-in preference, pushes updates on phase changes, and stops cleanly', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final bridge = _FakeLiveActivityBridge(supported: true);

    final session1 = ProviderContainer(
      overrides: <Override>[
        appDatabaseProvider.overrideWithValue(db),
        liveFlightActivityBridgeProvider.overrideWithValue(bridge),
      ],
    );
    await session1.read(flightsControllerProvider.notifier).whenHydrated;
    await session1.read(liveActivityControllerProvider.notifier).whenHydrated;

    // Disabled by default
    expect(session1.read(liveActivityControllerProvider).isEnabled, isFalse);
    expect(bridge.pushedPayloads, isEmpty);

    // Load a flight & enable Live Activity
    session1.read(flightsControllerProvider.notifier).loadDemoFlights();
    await session1.read(liveActivityControllerProvider.notifier).setEnabled(true);

    expect(session1.read(liveActivityControllerProvider).isEnabled, isTrue);
    expect(session1.read(liveActivityControllerProvider).isActive, isTrue);
    expect(bridge.permissionRequests, greaterThanOrEqualTo(1));
    expect(bridge.pushedPayloads, hasLength(1));

    // Simulating a phase change automatically pushes updated telemetry natively
    session1
        .read(flightsControllerProvider.notifier)
        .setSimulatedPhase(FlightPhase.boardingActive);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bridge.pushedPayloads.length, greaterThanOrEqualTo(2));
    expect(bridge.pushedPayloads.last.phaseName, FlightPhase.boardingActive.name);

    session1.dispose();

    // Session 2 hydrates persisted enabled preference from Drift
    final bridge2 = _FakeLiveActivityBridge(supported: true);
    final session2 = ProviderContainer(
      overrides: <Override>[
        appDatabaseProvider.overrideWithValue(db),
        liveFlightActivityBridgeProvider.overrideWithValue(bridge2),
      ],
    );
    addTearDown(session2.dispose);
    await session2.read(liveActivityControllerProvider.notifier).whenHydrated;
    expect(session2.read(liveActivityControllerProvider).isEnabled, isTrue);

    // Disabling calls stop() and persists false
    await session2.read(liveActivityControllerProvider.notifier).setEnabled(false);
    expect(bridge2.stopCalls, 1);
    expect(session2.read(liveActivityControllerProvider).isEnabled, isFalse);
  });

  testWidgets('LiveActivitySheet shows lock-screen preview and pins/stops selected flight', (WidgetTester tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final bridge = _FakeLiveActivityBridge(supported: true);

    final container = ProviderContainer(
      overrides: <Override>[
        appDatabaseProvider.overrideWithValue(db),
        liveFlightActivityBridgeProvider.overrideWithValue(bridge),
      ],
    );
    addTearDown(container.dispose);

    await container.read(flightsControllerProvider.notifier).whenHydrated;
    await container.read(liveActivityControllerProvider.notifier).whenHydrated;
    container.read(flightsControllerProvider.notifier).loadDemoFlights();

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: FlightyTheme.dark(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: LiveActivitySheet()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Live Flight Activity'), findsOneWidget);
    expect(find.text('OFF'), findsOneWidget);

    await tester.tap(find.text('Pin Selected Flight'));
    await tester.pumpAndSettle();

    expect(find.text('LIVE'), findsOneWidget);
    expect(bridge.pushedPayloads, isNotEmpty);

    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();

    expect(find.text('OFF'), findsOneWidget);
    expect(bridge.stopCalls, 1);
  });
}
