import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:flight_tracker/app/app.dart';
import 'package:flight_tracker/core/utils/bcbp_parser.dart';
import 'package:flight_tracker/data/local/database/app_database.dart';
import 'package:flight_tracker/data/local/local_database_providers.dart';
import 'package:flight_tracker/features/flights/state/flights_controller.dart';
import 'package:flight_tracker/features/flights/widgets/boarding_pass_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BcbpParser (IATA Resolution 792 & .pkpass)', () {
    test('parses single-leg IATA BCBP barcode and converts to Flight', () {
      final nowUtc = DateTime.utc(2026, 11, 1);
      final legs = BcbpParser.parseBarcode(
        BcbpParser.sampleBcbp,
        nowUtc: nowUtc,
      );

      expect(legs, hasLength(1));
      final leg = legs.first;
      expect(leg.passengerName, 'Jane Doe');
      expect(leg.confirmationCode, 'ABC123');
      expect(leg.originIata, 'SFO');
      expect(leg.destinationIata, 'PTY');
      expect(leg.airlineCode, 'CM');
      expect(leg.flightNumber, '209');
      expect(leg.cabinClass, 'Economy');
      expect(leg.seatNumber, '14A');
      // Day 320 of 2026 (non-leap year) is Nov 16, 2026
      expect(leg.departureDateUtc.year, 2026);
      expect(leg.departureDateUtc.month, 11);
      expect(leg.departureDateUtc.day, 16);

      final flight = leg.toFlight(nowUtc: nowUtc);
      expect(flight.designator, 'CM 209');
      expect(flight.routeLabel, 'SFO → PTY');
      expect(flight.passenger?.seatNumber, '14A');
      expect(flight.passenger?.confirmationCode, 'ABC123');
      expect(flight.passenger?.boardingPassBarcode, BcbpParser.sampleBcbp);
      expect(flight.distanceMiles, greaterThan(3000));
    });

    test('parses multi-leg IATA BCBP (M2) with two connecting flights', () {
      // Leg 1: SFO -> PTY CM 209 day 320, variable size 00
      // Leg 2: PTY -> BOG CM 155 day 320, variable size 00
      const multiLeg =
          'M2DOE/JOHN            EXYZ789 SFOPTYCM 0209 320J002A0010 100'
          'XYZ789 PTYBOGCM 0155 320J003F0011 100';

      final legs = BcbpParser.parseBarcode(
        multiLeg,
        nowUtc: DateTime.utc(2026, 11, 10),
      );

      expect(legs, hasLength(2));
      expect(legs[0].routeLabel, 'SFO → PTY');
      expect(legs[0].designator, 'CM 209');
      expect(legs[0].cabinClass, 'Business');
      expect(legs[0].seatNumber, '2A');

      expect(legs[1].routeLabel, 'PTY → BOG');
      expect(legs[1].designator, 'CM 155');
      expect(legs[1].seatNumber, '3F');
    });

    test('parses .pkpass ZIP archive with pass.json gate, terminal, and exact timestamp', () {
      final passJson = jsonEncode(<String, dynamic>{
        'formatVersion': 1,
        'relevantDate': '2026-11-16T15:30:00Z',
        'barcodes': <Map<String, dynamic>>[
          <String, dynamic>{
            'format': 'PKBarcodeFormatAztec',
            'message': BcbpParser.sampleBcbp,
          },
        ],
        'boardingPass': <String, dynamic>{
          'transitType': 'PKTransitTypeAir',
          'headerFields': <Map<String, dynamic>>[
            <String, dynamic>{'key': 'gate', 'label': 'GATE', 'value': 'B18'},
            <String, dynamic>{'key': 'terminal', 'label': 'TERMINAL', 'value': 'INTL'},
          ],
          'auxiliaryFields': <Map<String, dynamic>>[
            <String, dynamic>{'key': 'boardingGroup', 'label': 'GROUP', 'value': '2'},
          ],
        },
      });
      final passBytes = utf8.encode(passJson);
      final archive = Archive()
        ..addFile(ArchiveFile('pass.json', passBytes.length, passBytes));
      final zipBytes = Uint8List.fromList(ZipEncoder().encode(archive));

      expect(BcbpParser.isPkpassBytes(zipBytes, fileName: 'ticket.pkpass'), isTrue);

      final legs = BcbpParser.parsePkpassBytes(
        zipBytes,
        nowUtc: DateTime.utc(2026, 11, 1),
      );
      expect(legs, hasLength(1));
      expect(legs.first.originIata, 'SFO');
      expect(legs.first.destinationIata, 'PTY');
      expect(legs.first.departureGate, 'B18');
      expect(legs.first.departureTerminal, 'INTL');
      expect(legs.first.boardingZone, '2');
      expect(legs.first.hasExplicitTime, isTrue);
      expect(legs.first.departureDateUtc, DateTime.utc(2026, 11, 16, 15, 30));
    });
  });

  testWidgets(
    'FlightCard shows Wallet button and BoardingPassSheet confirms & logs parsed BCBP flight',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final container = ProviderContainer(
        overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);

      await container.read(flightsControllerProvider.notifier).whenHydrated;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FlightTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Open Boarding Pass sheet from onboarding CTA
      await tester.tap(find.text('Import Boarding Pass'));
      await tester.pumpAndSettle();
      expect(find.byType(BoardingPassSheet), findsOneWidget);

      // Tap "Try Sample Pass" to populate & preview parsed confirmation card
      await tester.tap(
        find.byKey(const ValueKey<String>('boarding_pass_try_sample')),
      );
      await tester.pumpAndSettle();

      expect(find.text('SFO → PTY'), findsOneWidget);
      expect(find.text('CM 209'), findsOneWidget);
      expect(find.text('SEAT 14A'), findsOneWidget);
      expect(find.text('PNR ABC123'), findsOneWidget);

      // Confirm & Log Flight
      await tester.tap(
        find.byKey(const ValueKey<String>('boarding_pass_confirm_btn')),
      );
      await tester.pumpAndSettle();

      final state = container.read(flightsControllerProvider);
      expect(state.flights, hasLength(1));
      expect(state.flights.first.designator, 'CM 209');
      expect(state.flights.first.passenger?.seatNumber, '14A');

      // Hero FlightCard now displays the quick "Wallet" button
      expect(
        find.byKey(const ValueKey<String>('flight_card_wallet_btn')),
        findsOneWidget,
      );
    },
  );
}
