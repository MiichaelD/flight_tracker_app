import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flight_tracker/app/app.dart';
import 'package:flight_tracker/core/data/airport_directory.dart';
import 'package:flight_tracker/data/local/database/app_database.dart';
import 'package:flight_tracker/data/local/local_database_providers.dart';
import 'package:flight_tracker/data/remote/airport_status_service.dart';
import 'package:flight_tracker/data/remote/aviation_weather_service.dart';
import 'package:flight_tracker/features/airports/airport_status_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const String _sampleFaaXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<AIRPORT_STATUS_INFORMATION>
  <Update_Time>Wed Dec 31 23:00:00 2026 GMT</Update_Time>
  <Delay_type>
    <Name>Ground Stop Programs</Name>
    <Ground_Stop_List>
      <Program>
        <ARPT>EWR</ARPT>
        <Reason>thunderstorms</Reason>
        <End_Time>8:00 pm EST</End_Time>
      </Program>
    </Ground_Stop_List>
  </Delay_type>
  <Delay_type>
    <Name>Ground Delay Programs</Name>
    <Ground_Delay_List>
      <Ground_Delay>
        <ARPT>SFO</ARPT>
        <Reason>low ceilings</Reason>
        <Avg>52 minutes</Avg>
        <Max>1 hour and 30 minutes</Max>
      </Ground_Delay>
      <Ground_Delay>
        <ARPT>ORD</ARPT>
        <Reason>wind</Reason>
        <Avg>25 minutes</Avg>
      </Ground_Delay>
    </Ground_Delay_List>
  </Delay_type>
  <Delay_type>
    <Name>General Arrival/Departure Delay Info</Name>
    <Arrival_Departure_Delay_List>
      <Delay>
        <ARPT>JFK</ARPT>
        <Reason>volume</Reason>
        <Arrival_Departure Type="Departure">
          <Min>16 minutes</Min>
          <Max>30 minutes</Max>
          <Trend>Increasing</Trend>
        </Arrival_Departure>
      </Delay>
    </Arrival_Departure_Delay_List>
  </Delay_type>
  <Delay_type>
    <Name>Airport Closures</Name>
    <Airport_Closure_List>
      <Airport>
        <ARPT>LAX</ARPT>
        <Reason>runway maintenance</Reason>
        <Reopen>06:00 UTC</Reopen>
      </Airport>
    </Airport_Closure_List>
  </Delay_type>
</AIRPORT_STATUS_INFORMATION>
''';

void main() {
  group('AirportStatusService (M16)', () {
    test('parses FAA NAS XML Ground Stops, Ground Delays, Delays, and Closures', () {
      final parsed = AirportStatusService.parseFaaNasXml(
        _sampleFaaXml,
        DateTime.utc(2026, 12, 31, 23, 0),
      );

      expect(parsed.keys, containsAll(<String>['EWR', 'SFO', 'ORD', 'JFK', 'LAX']));
      expect(parsed['EWR']!.level, AirportStatusLevel.disrupted);
      expect(parsed['EWR']!.headline, 'Ground Stop');
      expect(parsed['EWR']!.source, AirportStatusSource.faaNas);

      expect(parsed['SFO']!.level, AirportStatusLevel.disrupted);
      expect(parsed['SFO']!.avgDelayMinutes, 52);

      expect(parsed['ORD']!.level, AirportStatusLevel.delays);
      expect(parsed['ORD']!.avgDelayMinutes, 25);

      expect(parsed['JFK']!.level, AirportStatusLevel.delays);
      expect(parsed['JFK']!.headline, contains('Departure Delay'));

      expect(parsed['LAX']!.level, AirportStatusLevel.disrupted);
      expect(parsed['LAX']!.headline, 'Airport Closure');
    });

    test('falls back to keyless Open-Meteo delay risk for global airports', () async {
      final mockClient = MockClient((http.Request req) async {
        if (req.url.host == 'nasstatus.faa.gov') {
          return http.Response('Service unavailable', 503);
        }
        // Open-Meteo request
        final lat = double.parse(req.url.queryParameters['latitude']!);
        // LHR ~51.47 => clear VFR; HND ~35.55 => thunderstorm
        final isTokyo = (lat - 35.55).abs() < 1.0;
        return http.Response(
          jsonEncode(<String, dynamic>{
            'current': <String, dynamic>{
              'temperature_2m': isTokyo ? 26.0 : 14.0,
              'precipitation': isTokyo ? 12.0 : 0.0,
              'weather_code': isTokyo ? 95 : 0,
              'wind_speed_10m': isTokyo ? 42.0 : 10.0,
              'wind_direction_10m': 240.0,
            },
            'hourly': <String, dynamic>{
              'visibility': List<double>.filled(24, isTokyo ? 2500.0 : 20000.0),
            },
          }),
          200,
        );
      });

      final weatherService = AviationWeatherService(httpClient: mockClient);
      final statusService = AirportStatusService(
        httpClient: mockClient,
        weatherService: weatherService,
      );

      final result = await statusService.fetchAirportStatuses(
        <dynamic>[
          AirportDirectory.resolve('LHR'),
          AirportDirectory.resolve('HND'),
        ].cast(),
      );

      expect(result.faaFeedSucceeded, isFalse);
      expect(result.statusesByIata['LHR']!.level, AirportStatusLevel.normal);
      expect(result.statusesByIata['LHR']!.source, AirportStatusSource.openMeteo);
      expect(result.statusesByIata['HND']!.level, AirportStatusLevel.disrupted);
      expect(result.statusesByIata['HND']!.headline, 'Thunderstorms');
    });

    test('classifies airport regions accurately', () {
      expect(
        AirportRegion.classify(AirportDirectory.resolve('SFO')),
        AirportRegion.northAmerica,
      );
      expect(
        AirportRegion.classify(AirportDirectory.resolve('MEX')),
        AirportRegion.latinAmerica,
      );
      expect(
        AirportRegion.classify(AirportDirectory.resolve('LHR')),
        AirportRegion.europe,
      );
      expect(
        AirportRegion.classify(AirportDirectory.resolve('HND')),
        AirportRegion.asiaPacific,
      );
    });
  });

  test('AirportStatusController persists Favorite Airports across Drift restarts', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    final s1 = ProviderContainer(
      overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
    );
    await s1.read(airportStatusControllerProvider.notifier).whenHydrated;
    expect(s1.read(airportStatusControllerProvider).favoriteAirports, isEmpty);

    await s1.read(airportStatusControllerProvider.notifier).toggleFavorite('SFO');
    await s1.read(airportStatusControllerProvider.notifier).toggleFavorite('HND');
    expect(
      s1.read(airportStatusControllerProvider).favoriteAirports,
      containsAll(<String>['SFO', 'HND']),
    );
    s1.dispose();

    // Fresh restart hydrates persisted favorite airports
    final s2 = ProviderContainer(
      overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(s2.dispose);
    await s2.read(airportStatusControllerProvider.notifier).whenHydrated;
    expect(
      s2.read(airportStatusControllerProvider).favoriteAirports,
      equals(<String>{'SFO', 'HND'}),
    );
  });

  testWidgets(
    'Control Tower button opens Airports Status view with favorites and region filters',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final mockClient = MockClient((http.Request req) async {
        if (req.url.host == 'nasstatus.faa.gov') {
          return http.Response(_sampleFaaXml, 200);
        }
        return http.Response(
          jsonEncode(<String, dynamic>{
            'current': <String, dynamic>{
              'temperature_2m': 16.0,
              'precipitation': 0.0,
              'weather_code': 0,
              'wind_speed_10m': 12.0,
              'wind_direction_10m': 270.0,
            },
            'hourly': <String, dynamic>{
              'visibility': List<double>.filled(24, 24000.0),
            },
          }),
          200,
        );
      });

      final weatherSvc = AviationWeatherService(httpClient: mockClient);
      final statusSvc = AirportStatusService(
        httpClient: mockClient,
        weatherService: weatherSvc,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            appDatabaseProvider.overrideWithValue(db),
            airportStatusServiceProvider.overrideWithValue(statusSvc),
          ],
          child: const FlightTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Control Tower button on map top-right glass pill stack
      await tester.tap(
        find.byKey(const ValueKey<String>('map_control_tower_pill_btn')),
      );
      await tester.pumpAndSettle();

      // Airports Status view is active with FAA NAS delays loaded
      expect(find.text('Airport Status'), findsOneWidget);
      expect(find.text('FAA NAS'), findsWidgets);

      // Favorite SFO
      await tester.enterText(
        find.byKey(const ValueKey<String>('airports_status_search')),
        'SFO',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('favorite_airport_SFO')));
      await tester.pumpAndSettle();

      // Clear search and filter by Favorites region
      await tester.enterText(
        find.byKey(const ValueKey<String>('airports_status_search')),
        '',
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('airport_region_favorites')),
      );
      await tester.pumpAndSettle();

      expect(find.text('SFO'), findsWidgets);
      expect(find.text('LHR'), findsNothing);

      // Switch to Europe region filter (scroll horizontal region bar first)
      final europeChip =
          find.byKey(const ValueKey<String>('airport_region_europe'));
      await tester.ensureVisible(europeChip);
      await tester.pumpAndSettle();
      await tester.tap(europeChip);
      await tester.pumpAndSettle();
      expect(find.text('LHR'), findsWidgets);
    },
  );
}
