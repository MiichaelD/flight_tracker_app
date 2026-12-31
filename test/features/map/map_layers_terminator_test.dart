import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flight_tracker/app/app.dart';
import 'package:flight_tracker/core/math/solar_terminator.dart';
import 'package:flight_tracker/data/local/database/app_database.dart';
import 'package:flight_tracker/data/local/local_database_providers.dart';
import 'package:flight_tracker/features/map/map_layers_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('SolarTerminator (M15)', () {
    test('computes accurate solar declination and subsolar longitude', () {
      // June solstice at 12:00 UTC: sun near Tropic of Cancer (+23.4°) & Prime Meridian (~0°)
      final juneSolstice = DateTime.utc(2026, 6, 21, 12, 0);
      final juneSub = SolarTerminator.subsolarPoint(juneSolstice);
      expect(juneSub.latitude, inInclusiveRange(22.5, 24.0));
      expect(juneSub.longitude.abs(), lessThan(5.0));

      // December solstice at 12:00 UTC: sun near Tropic of Capricorn (-23.4°)
      final decSolstice = DateTime.utc(2026, 12, 21, 12, 0);
      final decSub = SolarTerminator.subsolarPoint(decSolstice);
      expect(decSub.latitude, inInclusiveRange(-24.0, -22.5));
      expect(decSub.longitude.abs(), lessThan(5.0));

      // Polar day / night sanity checks
      expect(SolarTerminator.isDaylightAt(85.0, 0.0, juneSolstice), isTrue);
      expect(SolarTerminator.isDaylightAt(-85.0, 0.0, juneSolstice), isFalse);
      expect(SolarTerminator.isDaylightAt(85.0, 0.0, decSolstice), isFalse);
      expect(SolarTerminator.isDaylightAt(-85.0, 0.0, decSolstice), isTrue);
    });

    test('generates valid Web-Mercator night polygon closing on dark pole', () {
      final junePoly = SolarTerminator.nightPolygon(
        DateTime.utc(2026, 6, 21, 12, 0),
      );
      expect(junePoly.length, greaterThan(60));
      // Closes along South Pole (-85°) during Northern summer
      expect(junePoly.last.latitude, equals(-85.0));
      for (final p in junePoly) {
        expect(p.latitude, inInclusiveRange(-85.0, 85.0));
        expect(p.longitude, inInclusiveRange(-180.0, 180.0));
      }

      final decPoly = SolarTerminator.nightPolygon(
        DateTime.utc(2026, 12, 21, 12, 0),
      );
      // Closes along North Pole (+85°) during Northern winter
      expect(decPoly.last.latitude, equals(85.0));
    });
  });

  group('RainViewerService & MapLayersController (M15)', () {
    test('parses latest RainViewer radar frame URL template', () async {
      final mockClient = MockClient((http.Request req) async {
        expect(req.url.host, 'api.rainviewer.com');
        return http.Response(
          jsonEncode(<String, dynamic>{
            'host': 'https://tilecache.rainviewer.com',
            'radar': <String, dynamic>{
              'past': <Map<String, dynamic>>[
                <String, dynamic>{
                  'time': 1700000000,
                  'path': '/v2/radar/1700000000',
                },
              ],
            },
          }),
          200,
        );
      });

      final service = RainViewerService(httpClient: mockClient);
      final frame = await service.fetchLatestRadarFrame();
      expect(frame, isNotNull);
      expect(
        frame!.tileUrlTemplate,
        'https://tilecache.rainviewer.com/v2/radar/1700000000/256/{z}/{x}/{y}/2/1_1.png',
      );
    });

    test('persists map style, weather layer, and terminator toggle in Drift', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final s1 = ProviderContainer(
        overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
      );
      await s1.read(mapLayersControllerProvider.notifier).whenHydrated;

      await s1
          .read(mapLayersControllerProvider.notifier)
          .setBaseStyle(MapBaseStyle.satellite);
      await s1
          .read(mapLayersControllerProvider.notifier)
          .setWeatherLayer(WeatherRadarLayer.noaaNexradUs);
      await s1
          .read(mapLayersControllerProvider.notifier)
          .setTerminatorVisible(false);
      s1.dispose();

      // Fresh restart hydrates persisted map layer choices
      final s2 = ProviderContainer(
        overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(s2.dispose);
      await s2.read(mapLayersControllerProvider.notifier).whenHydrated;
      final restored = s2.read(mapLayersControllerProvider);
      expect(restored.baseStyle, MapBaseStyle.satellite);
      expect(restored.weatherLayer, WeatherRadarLayer.noaaNexradUs);
      expect(restored.showTerminator, isFalse);
      expect(restored.activeWeatherTileUrl, MapLayersState.noaaNexradTileUrl);
    });
  });

  testWidgets(
    'top-right floating glass pill stack switches map style, weather radar + legend, and terminator',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
          child: const FlightTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Terminator polygon layer is active by default
      expect(
        find.byKey(const ValueKey<String>('solar_terminator_layer')),
        findsOneWidget,
      );

      // Toggle terminator OFF via top-right glass pill button
      await tester.tap(
        find.byKey(const ValueKey<String>('map_terminator_pill_btn')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('solar_terminator_layer')),
        findsNothing,
      );

      // Toggle terminator back ON
      await tester.tap(
        find.byKey(const ValueKey<String>('map_terminator_pill_btn')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('solar_terminator_layer')),
        findsOneWidget,
      );

      // Open Map Style sheet and switch to Satellite Imagery
      await tester.tap(find.byKey(const ValueKey<String>('map_style_pill_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Satellite Imagery'), findsOneWidget);
      expect(find.text('Terrain & Physical'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('map_style_satellite')));
      await tester.pumpAndSettle();

      // Verify Esri World_Imagery TileLayer is mounted
      final tileLayers =
          tester.widgetList<TileLayer>(find.byType(TileLayer)).toList();
      expect(
        tileLayers.any((t) => (t.urlTemplate ?? '').contains('World_Imagery')),
        isTrue,
      );

      // Open Weather Layers sheet and enable NOAA / IEM US NEXRAD
      await tester.tap(
        find.byKey(const ValueKey<String>('map_weather_pill_btn')),
      );
      await tester.pumpAndSettle();
      expect(find.text('RainViewer Global Radar'), findsOneWidget);
      expect(find.text('NOAA / IEM US NEXRAD'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('weather_layer_nexrad')),
      );
      await tester.pumpAndSettle();

      // Dismiss bottom sheet by tapping barrier or back
      Navigator.of(tester.element(find.text('Weather Layers'))).pop();
      await tester.pumpAndSettle();

      // Floating Rain/Snow legend pill & NEXRAD tile layer are visible
      expect(
        find.byKey(const ValueKey<String>('weather_radar_legend_pill')),
        findsOneWidget,
      );
      expect(find.text('NOAA NEXRAD'), findsOneWidget);
      final updatedLayers =
          tester.widgetList<TileLayer>(find.byType(TileLayer)).toList();
      expect(
        updatedLayers
            .any((t) => (t.urlTemplate ?? '').contains('nexrad-n0q-900913')),
        isTrue,
      );
    },
  );
}
