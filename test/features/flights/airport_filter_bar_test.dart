import 'package:drift/native.dart';
import 'package:flight_tracker/app/app.dart';
import 'package:flight_tracker/core/utils/country_flag.dart';
import 'package:flight_tracker/data/local/database/app_database.dart';
import 'package:flight_tracker/data/local/local_database_providers.dart';
import 'package:flight_tracker/features/flights/state/flights_controller.dart';
import 'package:flight_tracker/features/flights/widgets/unified_filter_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'countryFlagEmoji converts valid ISO alpha-2 codes and ignores unknown codes',
    () {
      expect(countryFlagEmoji('US'), '🇺🇸');
      expect(countryFlagEmoji('pa'), '🇵🇦');
      expect(countryFlagEmoji('GB'), '🇬🇧');
      expect(countryFlagEmoji('MX'), '🇲🇽');
      expect(countryFlagEmoji('XX'), '');
      expect(countryFlagEmoji(null), '');
      expect(countryFlagEmoji('USA'), '');
    },
  );

  testWidgets(
    'UnifiedFilterBar merges Time, Airports, and status filters with multi-select dialogs and Clear All',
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
      container.read(flightsControllerProvider.notifier).importFromText('''
SFO - PTY 2026 Nov
PTY - SFO 2026 Dec
SFO - LHR 2025 Oct
LAX - MEX 2024 Apr
''');
      await container.read(flightsControllerProvider.notifier).whenIdle;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FlightTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();

      final barFinder = find.byType(UnifiedFilterBar);
      expect(barFinder, findsOneWidget);

      // Single bar contains Time, Airports, and All/Upcoming/Logbook filters
      expect(
        find.byKey(const ValueKey<String>('unified_filter_time_chip')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('unified_filter_airport_chip')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: barFinder, matching: find.text('All')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: barFinder, matching: find.text('Upcoming')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: barFinder, matching: find.text('Logbook')),
        findsOneWidget,
      );

      // -----------------------------------------------------------------------
      // 1) Open Time Filter Dialog -> multi-select 2026 + 2024 -> Clear All
      // -----------------------------------------------------------------------
      await tester.tap(
        find.byKey(const ValueKey<String>('unified_filter_time_chip')),
      );
      await tester.pumpAndSettle();

      final timeDialog = find.byType(TimeFilterDialog);
      expect(timeDialog, findsOneWidget);

      // Select 2026 (2 flights) and 2024 (1 flight) -> 3 flights total
      await tester.tap(
        find.descendant(of: timeDialog, matching: find.text('2026')),
      );
      await tester.pumpAndSettle();
      expect(
        container.read(flightsControllerProvider).selectedYears,
        <int>{2026},
      );
      expect(
        container.read(flightsControllerProvider).dateFilteredFlights,
        hasLength(2),
      );

      await tester.tap(
        find.descendant(of: timeDialog, matching: find.text('2024')),
      );
      await tester.pumpAndSettle();
      expect(
        container.read(flightsControllerProvider).selectedYears,
        <int>{2026, 2024},
      );
      expect(
        container.read(flightsControllerProvider).dateFilteredFlights,
        hasLength(3),
      );

      // Close Time dialog and verify chip displays multi-year summary
      await tester.tap(find.byKey(const ValueKey<String>('time_dialog_done')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: barFinder, matching: find.text('2026, 2024')),
        findsOneWidget,
      );

      // Re-open Time dialog and tap Clear All
      await tester.tap(
        find.byKey(const ValueKey<String>('unified_filter_time_chip')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('time_dialog_clear_all')),
      );
      await tester.pumpAndSettle();
      expect(container.read(flightsControllerProvider).hasDateFilter, isFalse);
      expect(
        container.read(flightsControllerProvider).dateFilteredFlights,
        hasLength(4),
      );
      await tester.tap(find.byKey(const ValueKey<String>('time_dialog_done')));
      await tester.pumpAndSettle();

      // -----------------------------------------------------------------------
      // 2) Open Airport Filter Dialog -> verify frequency order, flags, search,
      //    multi-select, and Clear All
      // -----------------------------------------------------------------------
      await tester.tap(
        find.byKey(const ValueKey<String>('unified_filter_airport_chip')),
      );
      await tester.pumpAndSettle();

      final airportDialog = find.byType(AirportFilterDialog);
      expect(airportDialog, findsOneWidget);

      // Shows total airports count when no search query is typed (SFO, PTY, LHR, LAX, MEX = 5)
      expect(
        find.descendant(
          of: airportDialog,
          matching: find.text('5 AIRPORTS'),
        ),
        findsOneWidget,
      );

      // Flags appear inside AirportFilterDialog
      expect(
        find.descendant(of: airportDialog, matching: find.text('🇺🇸')),
        findsAtLeastNWidgets(1),
      );
      expect(
        find.descendant(of: airportDialog, matching: find.text('🇵🇦')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: airportDialog, matching: find.text('🇬🇧')),
        findsOneWidget,
      );

      // Frequency order: SFO (3) above PTY (2) above LHR (1)
      final sfoY = tester
          .getTopLeft(
            find.descendant(of: airportDialog, matching: find.text('SFO')),
          )
          .dy;
      final ptyY = tester
          .getTopLeft(
            find.descendant(of: airportDialog, matching: find.text('PTY')),
          )
          .dy;
      final lhrY = tester
          .getTopLeft(
            find.descendant(of: airportDialog, matching: find.text('LHR')),
          )
          .dy;
      expect(sfoY, lessThan(ptyY));
      expect(ptyY, lessThan(lhrY));

      // Search case-insensitively for "lhr" and select LHR
      await tester.enterText(
        find.byKey(const ValueKey<String>('airport_dialog_search')),
        'lhr',
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: airportDialog,
          matching: find.text('1 OF 5 AIRPORTS'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: airportDialog, matching: find.text('LHR')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: airportDialog, matching: find.text('MEX')),
        findsNothing,
      );

      await tester.tap(
        find.descendant(of: airportDialog, matching: find.text('LHR')),
      );
      await tester.pumpAndSettle();
      expect(
        container.read(flightsControllerProvider).selectedAirports,
        <String>{'LHR'},
      );
      expect(
        container.read(flightsControllerProvider).scopedFlights,
        hasLength(1),
      );

      // Search case-insensitively for "mex" and stack a second airport (multi-select -> 2 flights)
      await tester.enterText(
        find.byKey(const ValueKey<String>('airport_dialog_search')),
        'mex',
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: airportDialog, matching: find.text('MEX')),
      );
      await tester.pumpAndSettle();
      expect(
        container.read(flightsControllerProvider).selectedAirports,
        <String>{'LHR', 'MEX'},
      );
      expect(
        container.read(flightsControllerProvider).scopedFlights,
        hasLength(2),
      );

      // Clear All inside Airport dialog resets selected airports
      await tester.tap(
        find.byKey(const ValueKey<String>('airport_dialog_clear_all')),
      );
      await tester.pumpAndSettle();
      expect(
        container.read(flightsControllerProvider).selectedAirports,
        isEmpty,
      );
      expect(
        container.read(flightsControllerProvider).scopedFlights,
        hasLength(4),
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('airport_dialog_done')),
      );
      await tester.pumpAndSettle();

      // -----------------------------------------------------------------------
      // 3) Verify multi-year persistence across restart
      // -----------------------------------------------------------------------
      container.read(flightsControllerProvider.notifier).toggleYearFilter(2026);
      container.read(flightsControllerProvider.notifier).toggleYearFilter(2025);
      await tester.pumpAndSettle();

      // Clear All chip appears on the unified bar when filters are active
      final clearBarFinder =
          find.byKey(const ValueKey<String>('unified_filter_clear_all_chip'));
      expect(clearBarFinder, findsOneWidget);

      await container.read(flightsControllerProvider.notifier).whenIdle;

      final restarted = ProviderContainer(
        overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(restarted.dispose);
      await restarted.read(flightsControllerProvider.notifier).whenHydrated;

      expect(
        restarted.read(flightsControllerProvider).selectedYears,
        <int>{2025, 2026},
      );
      expect(
        restarted.read(flightsControllerProvider).dateFilteredFlights,
        hasLength(3),
      );
    },
  );
}
