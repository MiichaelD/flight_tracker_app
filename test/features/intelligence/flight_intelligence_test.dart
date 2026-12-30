import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flight_tracker/core/data/airport_directory.dart';
import 'package:flight_tracker/data/local/database/app_database.dart';
import 'package:flight_tracker/data/local/local_database_providers.dart';
import 'package:flight_tracker/data/remote/aviation_weather_service.dart';
import 'package:flight_tracker/data/remote/flight_enrichment_service.dart';
import 'package:flight_tracker/domain/models/models.dart';
import 'package:flight_tracker/features/flights/state/flights_controller.dart';
import 'package:flight_tracker/features/intelligence/flight_intelligence_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Flight _buildFlight({
  String id = 'f-ba286',
  String airlineCode = 'BA',
  String flightNumber = '286',
}) {
  final now = DateTime.utc(2026, 12, 29, 18, 0);
  return Flight(
    id: id,
    airlineCode: airlineCode,
    flightNumber: flightNumber,
    origin: AirportDirectory.resolve('SFO'),
    destination: AirportDirectory.resolve('LHR'),
    schedule: FlightSchedule(
      scheduledDeparture: DateTime.utc(2026, 12, 30, 19, 30),
      scheduledArrival: DateTime.utc(2026, 12, 31, 5, 45),
    ),
    status: OperationalStatus.forPhase(FlightPhase.farOut, updatedAt: now),
    distanceMiles: 5367,
    createdAt: now,
    updatedAt: now,
    syncVersion: VectorTimestamp(
      modifiedAtUtc: now,
      deviceId: 'test-device',
      revision: 1,
    ),
  );
}

void main() {
  test('AviationWeatherService parses Open-Meteo weather, infers VFR/IFR, wind component, and delay risk', () async {
    var requestCount = 0;
    final mockClient = MockClient((http.Request req) async {
      requestCount++;
      expect(req.url.host, 'api.open-meteo.com');
      final lat = double.parse(req.url.queryParameters['latitude']!);
      final isOrigin = lat < 45; // SFO ~37.6, LHR ~51.47
      return http.Response(
        jsonEncode(<String, dynamic>{
          'current': <String, dynamic>{
            'temperature_2m': isOrigin ? 18.0 : 11.0,
            'precipitation': isOrigin ? 0.0 : 4.2,
            'weather_code': isOrigin ? 0 : 95, // Clear at SFO, Thunderstorm at LHR
            'wind_speed_10m': isOrigin ? 14.0 : 38.0,
            'wind_direction_10m': 240.0,
          },
          'hourly': <String, dynamic>{
            'visibility': List<int>.filled(24, isOrigin ? 16000 : 3200),
          },
        }),
        200,
      );
    });

    final service = AviationWeatherService(
      httpClient: mockClient,
      clock: () => DateTime.utc(2026, 12, 29, 12, 0),
    );
    addTearDown(service.dispose);

    final report = await service.fetchRouteWeather(
      origin: AirportDirectory.resolve('SFO'),
      destination: AirportDirectory.resolve('LHR'),
    );

    expect(report, isNotNull);
    expect(report!.origin.iataCode, 'SFO');
    expect(report.origin.temperatureC, 18.0);
    expect(report.origin.flightCategory, FlightCategory.vfr);
    expect(report.destination.iataCode, 'LHR');
    expect(report.destination.conditionLabel, 'Thunderstorm');
    expect(report.destination.flightCategory, FlightCategory.ifr);
    expect(report.delayRisk, WeatherDelayRisk.high);
    expect(requestCount, 2);

    // Subsequent call within cache TTL hits cache (no extra HTTP calls)
    final cached = await service.fetchRouteWeather(
      origin: AirportDirectory.resolve('SFO'),
      destination: AirportDirectory.resolve('LHR'),
    );
    expect(cached, isNotNull);
    expect(requestCount, 2);
  });

  test('FlightEnrichmentService merges AviationStack + OpenSky ADS-B live telemetry', () async {
    expect(FlightEnrichmentService.buildIcaoCallsign('BA', '286'), 'BAW286');
    expect(FlightEnrichmentService.buildIcaoCallsign('LOG', '001'), isNull);

    final mockClient = MockClient((http.Request req) async {
      if (req.url.host == 'api.aviationstack.com') {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'data': <Map<String, dynamic>>[
              <String, dynamic>{
                'airline': <String, dynamic>{'name': 'British Airways'},
                'departure': <String, dynamic>{
                  'terminal': 'I',
                  'gate': 'A12',
                  'delay': 15,
                },
                'arrival': <String, dynamic>{
                  'terminal': '5',
                  'gate': 'B36',
                  'baggage': '8',
                },
                'aircraft': <String, dynamic>{
                  'registration': 'G-XWBA',
                  'icao': 'A35K',
                },
              },
            ],
          }),
          200,
        );
      }

      if (req.url.host == 'opensky-network.org') {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'states': <List<dynamic>>[
              <dynamic>[
                '407795',
                'BAW286  ',
                'United Kingdom',
                1735495200,
                1735495200,
                -42.5, // lon
                52.1, // lat
                11582.4, // 38,000 ft in meters
                false,
                245.0, // ~548 mph in m/s
                55.0, // heading
                0.0, // vertical rate
              ],
            ],
          }),
          200,
        );
      }

      return http.Response('{}', 404);
    });

    final service = FlightEnrichmentService(
      httpClient: mockClient,
      clock: () => DateTime.utc(2026, 12, 29, 18, 0),
    );
    addTearDown(service.dispose);

    final result = await service.enrichFlight(
      _buildFlight(),
      provider: 'aviationstack',
      apiKey: 'demo-key',
    );

    expect(result.hasUpdates, isTrue);
    expect(result.foundLiveTelemetry, isTrue);
    expect(result.enrichedFlight.airlineName, 'British Airways');
    expect(result.enrichedFlight.logistics.departureGate, 'A12');
    expect(result.enrichedFlight.logistics.baggageCarousel, '8');
    expect(result.enrichedFlight.aircraft?.tailNumber, 'G-XWBA');
    expect(result.enrichedFlight.telemetry?.altitudeFt, closeTo(38000, 15));
    expect(result.enrichedFlight.telemetry?.isDeadReckoning, isFalse);
  });

  test('FlightIntelligenceController persists weather preference & API config across restarts', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    final s1 = ProviderContainer(
      overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
    );
    await s1.read(flightIntelligenceControllerProvider.notifier).whenHydrated;
    expect(s1.read(flightIntelligenceControllerProvider).isWeatherEnabled, isTrue);

    await s1
        .read(flightIntelligenceControllerProvider.notifier)
        .setWeatherEnabled(false);
    await s1
        .read(flightIntelligenceControllerProvider.notifier)
        .saveEnrichmentConfig(provider: 'aviationstack', apiKey: 'my-key');
    s1.dispose();

    final s2 = ProviderContainer(
      overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(s2.dispose);
    await s2.read(flightIntelligenceControllerProvider.notifier).whenHydrated;

    final restored = s2.read(flightIntelligenceControllerProvider);
    expect(restored.isWeatherEnabled, isFalse);
    expect(restored.provider, 'aviationstack');
    expect(restored.apiKey, 'my-key');
  });
}
