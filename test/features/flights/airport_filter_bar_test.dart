import 'package:drift/native.dart';
import 'package:flight_tracker/app/app.dart';
import 'package:flight_tracker/core/utils/country_flag.dart';
import 'package:flight_tracker/data/local/database/app_database.dart';
import 'package:flight_tracker/data/local/local_database_providers.dart';
import 'package:flight_tracker/features/flights/state/flights_controller.dart';
import 'package:flight_tracker/features/flights/widgets/airport_filter_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('countryFlagEmoji converts valid ISO alpha-2 codes and ignores unknown codes', () {
    expect(countryFlagEmoji('US'), '🇺🇸');
    expect(countryFlagEmoji('pa'), '🇵🇦');
    expect(countryFlagEmoji('GB'), '🇬🇧');
    expect(countryFlagEmoji('MX'), '🇲🇽');
    expect(countryFlagEmoji('XX'), '');
    expect(countryFlagEmoji(null), '');
    expect(countryFlagEmoji('USA'), '');
  });

  testWidgets('Main flight list renders frequency-sorted airport chips with flags and supports multi-select stacking', (WidgetTester tester) async {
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
    container.read(flightsControllerProvider.notifier).importFromText('''
SFO - PTY 2026 Nov
PTY - SFO 2026 Dec
SFO - LHR 2026 Oct
LAX - MEX 2026 Apr
''');
    await container.read(flightsControllerProvider.notifier).whenIdle;

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const FlightTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();

    final barFinder = find.byType(AirportFilterBar);
    expect(barFinder, findsOneWidget);

    // Flags for US, PA, GB, MX appear inside the airport filter bar
    expect(find.descendant(of: barFinder, matching: find.text('🇺🇸')), findsAtLeastNWidgets(1));
    expect(find.descendant(of: barFinder, matching: find.text('🇵🇦')), findsOneWidget);
    expect(find.descendant(of: barFinder, matching: find.text('🇬🇧')), findsOneWidget);

    // Verify SFO (3 visits) appears before PTY (2 visits) before LHR (1 visit)
    final sfoX = tester.getTopLeft(find.descendant(of: barFinder, matching: find.text('SFO'))).dx;
    final ptyX = tester.getTopLeft(find.descendant(of: barFinder, matching: find.text('PTY'))).dx;
    final lhrX = tester.getTopLeft(find.descendant(of: barFinder, matching: find.text('LHR'))).dx;
    expect(sfoX, lessThan(ptyX));
    expect(ptyX, lessThan(lhrX));

    // Tap LHR -> filters to 1 flight
    final lhrFinder = find.descendant(of: barFinder, matching: find.text('LHR'));
    await tester.ensureVisible(lhrFinder);
    await tester.pumpAndSettle();
    await tester.tap(lhrFinder);
    await tester.pumpAndSettle();
    expect(container.read(flightsControllerProvider).selectedAirports, <String>{'LHR'});
    expect(container.read(flightsControllerProvider).scopedFlights, hasLength(1));

    // Tap MEX -> stacks second airport (multi-select: 2 flights)
    final mexFinder = find.descendant(of: barFinder, matching: find.text('MEX'));
    await tester.ensureVisible(mexFinder);
    await tester.pumpAndSettle();
    await tester.tap(mexFinder);
    await tester.pumpAndSettle();
    expect(container.read(flightsControllerProvider).selectedAirports, <String>{'LHR', 'MEX'});
    expect(container.read(flightsControllerProvider).scopedFlights, hasLength(2));
  });
}
