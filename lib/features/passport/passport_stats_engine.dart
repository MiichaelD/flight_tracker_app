import '../../domain/models/models.dart';

/// Visit frequency for a single airport in the user's Passport logbook.
class AirportVisitStat {
  const AirportVisitStat({
    required this.airport,
    required this.visitCount,
    required this.departures,
    required this.arrivals,
  });

  final Airport airport;
  final int visitCount;
  final int departures;
  final int arrivals;
}

/// Frequency & cumulative distance for an undirected city pair (e.g. `SFO ↔ PTY`).
class RouteFrequencyStat {
  const RouteFrequencyStat({
    required this.iataA,
    required this.iataB,
    required this.flightCount,
    required this.totalMiles,
  });

  final String iataA;
  final String iataB;
  final int flightCount;
  final double totalMiles;

  String get label => '$iataA ↔ $iataB';
}

/// Generic ranked category entry (airlines, aircraft types).
class CategoryBreakdownStat {
  const CategoryBreakdownStat({
    required this.label,
    required this.count,
    required this.share,
  });

  final String label;
  final int count;

  /// Fraction in `0.0..1.0` relative to total counted flights.
  final double share;
}

/// Per-year mileage and flight count summary.
class YearTravelStat {
  const YearTravelStat({
    required this.year,
    required this.flightCount,
    required this.totalMiles,
    required this.totalDuration,
  });

  final int year;
  final int flightCount;
  final double totalMiles;
  final Duration totalDuration;
}

/// Complete aggregated Passport & Travel Stats snapshot computed from a set of
/// non-deleted, non-canceled flights.
class PassportStats {
  const PassportStats({
    required this.totalFlights,
    required this.totalMiles,
    required this.totalDuration,
    required this.uniqueAirportCount,
    required this.uniqueCountryCount,
    required this.uniqueAirlineCount,
    required this.uniqueAircraftCount,
    required this.topAirports,
    required this.countries,
    required this.airlines,
    required this.aircraftTypes,
    required this.yearlyStats,
    this.longestFlight,
    this.shortestFlight,
    this.topRoute,
  });

  static const double earthCircumferenceMiles = 24901.0;
  static const double averageMoonDistanceMiles = 238855.0;
  static const double kmPerMile = 1.609344;

  final int totalFlights;
  final double totalMiles;
  final Duration totalDuration;
  final int uniqueAirportCount;
  final int uniqueCountryCount;
  final int uniqueAirlineCount;
  final int uniqueAircraftCount;
  final List<AirportVisitStat> topAirports;
  final List<String> countries;
  final List<CategoryBreakdownStat> airlines;
  final List<CategoryBreakdownStat> aircraftTypes;
  final List<YearTravelStat> yearlyStats;
  final Flight? longestFlight;
  final Flight? shortestFlight;
  final RouteFrequencyStat? topRoute;

  bool get isEmpty => totalFlights == 0;

  double get totalKilometers => totalMiles * kmPerMile;

  double get earthCircumnavigations => totalMiles / earthCircumferenceMiles;

  double get moonProgressPercent =>
      (totalMiles / averageMoonDistanceMiles) * 100.0;

  AirportVisitStat? get topAirport =>
      topAirports.isEmpty ? null : topAirports.first;
}

/// Pure analytics engine computing [PassportStats] from any list of [Flight]s.
class PassportStatsEngine {
  const PassportStatsEngine();

  PassportStats compute(Iterable<Flight> rawFlights) {
    final active = rawFlights
        .where((f) => !f.isDeleted && !f.status.isCanceled)
        .toList(growable: false);

    if (active.isEmpty) {
      return const PassportStats(
        totalFlights: 0,
        totalMiles: 0,
        totalDuration: Duration.zero,
        uniqueAirportCount: 0,
        uniqueCountryCount: 0,
        uniqueAirlineCount: 0,
        uniqueAircraftCount: 0,
        topAirports: <AirportVisitStat>[],
        countries: <String>[],
        airlines: <CategoryBreakdownStat>[],
        aircraftTypes: <CategoryBreakdownStat>[],
        yearlyStats: <YearTravelStat>[],
      );
    }

    var totalMiles = 0.0;
    var totalMinutes = 0;

    final airportByIata = <String, Airport>{};
    final depCounts = <String, int>{};
    final arrCounts = <String, int>{};
    final countries = <String>{};
    final airlineCounts = <String, int>{};
    final aircraftCounts = <String, int>{};
    final routeCounts = <String, _MutableRoute>{};
    final yearBuckets = <int, _MutableYear>{};

    Flight? longest;
    Flight? shortest;

    for (final flight in active) {
      final miles = flight.distanceMiles ?? 0.0;
      totalMiles += miles;

      final durMins = flight.schedule.effectiveDuration.inMinutes;
      if (durMins > 0) {
        totalMinutes += durMins;
      }

      if (miles > 0) {
        if (longest == null || miles > (longest.distanceMiles ?? 0.0)) {
          longest = flight;
        }
        if (shortest == null || miles < (shortest.distanceMiles ?? double.infinity)) {
          shortest = flight;
        }
      }

      // Airports & countries
      final origCode = flight.origin.iataCode.toUpperCase();
      final destCode = flight.destination.iataCode.toUpperCase();
      airportByIata[origCode] = flight.origin;
      airportByIata[destCode] = flight.destination;
      depCounts[origCode] = (depCounts[origCode] ?? 0) + 1;
      arrCounts[destCode] = (arrCounts[destCode] ?? 0) + 1;

      if (flight.origin.countryCode.isNotEmpty &&
          flight.origin.countryCode != 'XX') {
        countries.add(flight.origin.countryCode.toUpperCase());
      }
      if (flight.destination.countryCode.isNotEmpty &&
          flight.destination.countryCode != 'XX') {
        countries.add(flight.destination.countryCode.toUpperCase());
      }

      // Undirected route frequency
      final first = origCode.compareTo(destCode) <= 0 ? origCode : destCode;
      final second = origCode.compareTo(destCode) <= 0 ? destCode : origCode;
      final routeKey = '$first-$second';
      final bucket = routeCounts.putIfAbsent(
        routeKey,
        () => _MutableRoute(first, second),
      );
      bucket.count++;
      bucket.miles += miles;

      // Airline breakdown (skip generic LOG placeholder when real airlines exist)
      final airlineLabel = (flight.airlineName != null &&
              flight.airlineName!.trim().isNotEmpty)
          ? '${flight.airlineName!.trim()} (${flight.airlineCode})'
          : flight.airlineCode.toUpperCase();
      if (flight.airlineCode.toUpperCase() != 'LOG') {
        airlineCounts[airlineLabel] = (airlineCounts[airlineLabel] ?? 0) + 1;
      }

      // Aircraft breakdown
      final model = flight.aircraft?.model.trim();
      if (model != null && model.isNotEmpty) {
        aircraftCounts[model] = (aircraftCounts[model] ?? 0) + 1;
      }

      // Yearly bucket
      final year = flight.schedule.scheduledDeparture.toUtc().year;
      final yBucket = yearBuckets.putIfAbsent(year, () => _MutableYear(year));
      yBucket.count++;
      yBucket.miles += miles;
      if (durMins > 0) yBucket.minutes += durMins;
    }

    // Build airport visit list
    final topAirports = airportByIata.entries.map((entry) {
      final code = entry.key;
      final deps = depCounts[code] ?? 0;
      final arrs = arrCounts[code] ?? 0;
      return AirportVisitStat(
        airport: entry.value,
        visitCount: deps + arrs,
        departures: deps,
        arrivals: arrs,
      );
    }).toList()
      ..sort((a, b) {
        final cmp = b.visitCount.compareTo(a.visitCount);
        return cmp != 0
            ? cmp
            : a.airport.iataCode.compareTo(b.airport.iataCode);
      });

    // Top route
    RouteFrequencyStat? topRoute;
    if (routeCounts.isNotEmpty) {
      final sortedRoutes = routeCounts.values.toList()
        ..sort((a, b) {
          final cmp = b.count.compareTo(a.count);
          return cmp != 0 ? cmp : b.miles.compareTo(a.miles);
        });
      final best = sortedRoutes.first;
      topRoute = RouteFrequencyStat(
        iataA: best.a,
        iataB: best.b,
        flightCount: best.count,
        totalMiles: best.miles,
      );
    }

    List<CategoryBreakdownStat> toBreakdown(Map<String, int> counts) {
      final total = counts.values.fold<int>(0, (s, v) => s + v);
      if (total == 0) return const <CategoryBreakdownStat>[];
      final list = counts.entries
          .map(
            (e) => CategoryBreakdownStat(
              label: e.key,
              count: e.value,
              share: e.value / total,
            ),
          )
          .toList()
        ..sort((a, b) {
          final cmp = b.count.compareTo(a.count);
          return cmp != 0 ? cmp : a.label.compareTo(b.label);
        });
      return list;
    }

    final yearlyStats = yearBuckets.values
        .map(
          (y) => YearTravelStat(
            year: y.year,
            flightCount: y.count,
            totalMiles: y.miles,
            totalDuration: Duration(minutes: y.minutes),
          ),
        )
        .toList()
      ..sort((a, b) => b.year.compareTo(a.year));

    final sortedCountries = countries.toList()..sort();
    final airlines = toBreakdown(airlineCounts);
    final aircraftTypes = toBreakdown(aircraftCounts);

    return PassportStats(
      totalFlights: active.length,
      totalMiles: totalMiles,
      totalDuration: Duration(minutes: totalMinutes),
      uniqueAirportCount: topAirports.length,
      uniqueCountryCount: sortedCountries.length,
      uniqueAirlineCount: airlines.length,
      uniqueAircraftCount: aircraftTypes.length,
      topAirports: topAirports,
      countries: sortedCountries,
      airlines: airlines,
      aircraftTypes: aircraftTypes,
      yearlyStats: yearlyStats,
      longestFlight: longest,
      shortestFlight: shortest,
      topRoute: topRoute,
    );
  }
}

class _MutableRoute {
  _MutableRoute(this.a, this.b);
  final String a;
  final String b;
  int count = 0;
  double miles = 0;
}

class _MutableYear {
  _MutableYear(this.year);
  final int year;
  int count = 0;
  double miles = 0;
  int minutes = 0;
}
