import 'package:flight_tracker/features/flights/state/flights_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FlightsController Date Range Slicing', () {
    test('slices flights, miles, airports, and available years by date range', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(flightsControllerProvider.notifier);
      notifier.importFromText('''
SFO - MEX 2024 Nov
SFO - ICN 2025 Dec
SFO - MEX 2026 Jan
OAK - GDL 2026 Jun
SFO - PTY 2026 Nov
''');

      var state = container.read(flightsControllerProvider);
      expect(state.flights, hasLength(5));
      expect(state.availableYears, <int>[2026, 2025, 2024]);
      expect(state.dateFilteredFlights, hasLength(5));

      final allTimeMiles = state.totalMiles;

      // Slice Jan 1, 2026 -> Today / Dec 22, 2026
      notifier.setDateRange(
        startUtc: DateTime.utc(2026, 1, 1),
        endUtc: DateTime.utc(2026, 12, 22),
        label: '2026 YTD',
      );

      state = container.read(flightsControllerProvider);
      expect(state.hasDateFilter, isTrue);
      expect(state.dateFilteredFlights, hasLength(3));
      expect(
        state.dateFilteredFlights
            .every((f) => f.schedule.scheduledDeparture.year == 2026),
        isTrue,
      );
      expect(state.totalMiles, lessThan(allTimeMiles));
      expect(state.selectedFlight, isNotNull);
      expect(state.selectedFlight!.schedule.scheduledDeparture.year, 2026);

      // Slice single year 2025 -> only SFO -> ICN
      notifier.setYearSlice(2025);
      state = container.read(flightsControllerProvider);
      expect(state.dateFilteredFlights, hasLength(1));
      expect(state.dateFilteredFlights.first.destination.iataCode, 'ICN');
      expect(state.uniqueAirportCount, 2);

      // Slice empty range -> handles null selectedFlight gracefully
      notifier.setDateRange(
        startUtc: DateTime.utc(2010, 1, 1),
        endUtc: DateTime.utc(2010, 12, 31),
      );
      state = container.read(flightsControllerProvider);
      expect(state.dateFilteredFlights, isEmpty);
      expect(state.selectedFlight, isNull);
      expect(state.totalMiles, 0.0);

      // Clear date range -> restores full dataset
      notifier.clearDateRange();
      state = container.read(flightsControllerProvider);
      expect(state.hasDateFilter, isFalse);
      expect(state.dateFilteredFlights, hasLength(5));
      expect(state.totalMiles, closeTo(allTimeMiles, 0.01));
    });
  });
}
