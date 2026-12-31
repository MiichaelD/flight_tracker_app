import 'package:drift/native.dart';
import 'package:flight_tracker/app/app.dart';
import 'package:flight_tracker/data/local/database/app_database.dart';
import 'package:flight_tracker/data/local/local_database_providers.dart';
import 'package:flight_tracker/data/remote/airport_status_service.dart';
import 'package:flight_tracker/data/remote/aviation_weather_service.dart';
import 'package:flight_tracker/features/airports/airport_status_controller.dart';
import 'package:flight_tracker/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

AirportStatusService _buildOfflineMockStatusService() {
  final client = MockClient((_) async => http.Response('', 503));
  return AirportStatusService(
    httpClient: client,
    weatherService: AviationWeatherService(httpClient: client),
  );
}

void main() {
  testWidgets(
    'floating bottom glass nav pill switches between My Flights, Passport, and Airports cleanly on mobile',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            appDatabaseProvider.overrideWithValue(db),
            airportStatusServiceProvider
                .overrideWithValue(_buildOfflineMockStatusService()),
          ],
          child: const FlightTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Load demo flights first
      final demoBtn = find.text('Try Sample Demo Flights (15-State Preview)');
      await tester.ensureVisible(demoBtn);
      await tester.tap(demoBtn);
      await tester.pumpAndSettle();

      // Switch to Passport tab via floating bottom nav pill
      await tester.tap(find.byKey(const ValueKey<String>('nav_tab_passport')));
      await tester.pumpAndSettle();
      expect(find.text('Flight Passport'), findsOneWidget);

      // Switch to Airports tab via floating bottom nav pill
      await tester.tap(find.byKey(const ValueKey<String>('nav_tab_airports')));
      await tester.pumpAndSettle();
      expect(find.text('Airport Status'), findsOneWidget);

      // Switch back to My Flights tab
      await tester.tap(find.byKey(const ValueKey<String>('nav_tab_flights')));
      await tester.pumpAndSettle();
      expect(find.text('SFO'), findsWidgets);
    },
  );

  testWidgets(
    'floating Quick Search searches flights, airports & notes and jumps to Add Flight / Scan Boarding Pass',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            appDatabaseProvider.overrideWithValue(db),
            airportStatusServiceProvider
                .overrideWithValue(_buildOfflineMockStatusService()),
          ],
          child: const FlightTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Try Sample Demo Flights (15-State Preview)'));
      await tester.pumpAndSettle();

      // Open Quick Search via floating magnifying glass button
      await tester.tap(
        find.byKey(const ValueKey<String>('floating_quick_search_btn')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Quick Search'), findsOneWidget);
      expect(find.text('Add Flight'), findsOneWidget);
      expect(find.text('Scan Boarding Pass'), findsOneWidget);

      // Search for Tokyo / HND
      await tester.enterText(
        find.byKey(const ValueKey<String>('quick_search_input')),
        'Tokyo',
      );
      await tester.pumpAndSettle();
      expect(find.text('HND'), findsWidgets);

      // Clear search and test Quick Jump to Scan Boarding Pass
      await tester.enterText(
        find.byKey(const ValueKey<String>('quick_search_input')),
        '',
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('quick_jump_scan_pass')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Import Boarding Pass'), findsOneWidget);

      // Dismiss Boarding Pass sheet and test Quick Jump to Add Flight
      Navigator.of(tester.element(find.text('Import Boarding Pass'))).pop();
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('floating_quick_search_btn')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('quick_jump_add_flight')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Add Trip / Flight'), findsOneWidget);
    },
  );

  test('Phase 6 (M15–M18) strings localize cleanly in English and Spanish', () async {
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    final es = await AppLocalizations.delegate.load(const Locale('es'));

    expect(en.mapStyleSatellite, 'Satellite Imagery');
    expect(es.mapStyleSatellite, 'Satélite');
    expect(en.weatherLayerRainViewer, 'RainViewer Global Radar');
    expect(es.weatherLayerRainViewer, 'Radar global RainViewer');
    expect(en.airportsSheetTitle, 'Airport Status');
    expect(es.airportsSheetTitle, 'Estado de aeropuertos');
    expect(en.yearInReviewBannerTitle(2026), 'Your 2026 Passport');
    expect(es.yearInReviewBannerTitle(2026), 'Tu Pasaporte 2026');
    expect(en.navMyFlights, 'My Flights');
    expect(es.navMyFlights, 'Mis Vuelos');
    expect(en.navPassport, 'Passport');
    expect(es.navPassport, 'Pasaporte');
    expect(en.navAirports, 'Airports');
    expect(es.navAirports, 'Aeropuertos');
    expect(en.quickSearchTitle, 'Quick Search');
    expect(es.quickSearchTitle, 'Búsqueda rápida');
  });
}
