import '../constants/aviation_constants.dart';
import '../data/airport_directory.dart';
import '../math/geo_point.dart';
import '../math/great_circle_engine.dart';

/// Result returned when inferring flight schedule details from a flight number
/// and/or route pair.
///
/// Designed as a clean seam for Phase 5 (M13) where online aviation API
/// lookups (FlightAware / AviationStack / OpenSky) will seamlessly enrich this
/// same result model.
class InferredFlightSchedule {
  const InferredFlightSchedule({
    required this.departureHourUtc,
    required this.departureMinuteUtc,
    required this.durationMinutes,
    required this.sourceLabel,
    this.originIata,
    this.destinationIata,
    this.aircraftModel,
    this.terminal,
  });

  final int departureHourUtc;
  final int departureMinuteUtc;
  final int durationMinutes;
  final String sourceLabel;
  final String? originIata;
  final String? destinationIata;
  final String? aircraftModel;
  final String? terminal;
}

class FlightScheduleInferrer {
  const FlightScheduleInferrer({
    this.greatCircle = const GreatCircleEngine(),
  });

  final GreatCircleEngine greatCircle;

  /// Lightweight built-in schedule patterns for common flagship flight numbers
  /// (offline heuristic until Phase 5 online flight lookup API is connected).
  static const Map<String, InferredFlightSchedule> _knownFlightPatterns =
      <String, InferredFlightSchedule>{
    'BA286': InferredFlightSchedule(
      departureHourUtc: 2,
      departureMinuteUtc: 30,
      durationMinutes: 620,
      originIata: 'SFO',
      destinationIata: 'LHR',
      aircraftModel: 'Airbus A350-1000',
      terminal: 'Intl T A',
      sourceLabel: 'Inferred from BA 286 schedule pattern',
    ),
    'BA285': InferredFlightSchedule(
      departureHourUtc: 10,
      departureMinuteUtc: 40,
      durationMinutes: 655,
      originIata: 'LHR',
      destinationIata: 'SFO',
      aircraftModel: 'Airbus A350-1000',
      terminal: 'Terminal 5',
      sourceLabel: 'Inferred from BA 285 schedule pattern',
    ),
    'JL1': InferredFlightSchedule(
      departureHourUtc: 20,
      departureMinuteUtc: 55,
      durationMinutes: 675,
      originIata: 'SFO',
      destinationIata: 'HND',
      aircraftModel: 'Boeing 777-300ER',
      terminal: 'Intl T A',
      sourceLabel: 'Inferred from JL 1 schedule pattern',
    ),
    'JL001': InferredFlightSchedule(
      departureHourUtc: 20,
      departureMinuteUtc: 55,
      durationMinutes: 675,
      originIata: 'SFO',
      destinationIata: 'HND',
      aircraftModel: 'Boeing 777-300ER',
      terminal: 'Intl T A',
      sourceLabel: 'Inferred from JL 001 schedule pattern',
    ),
    'UA512': InferredFlightSchedule(
      departureHourUtc: 16,
      departureMinuteUtc: 0,
      durationMinutes: 325,
      originIata: 'SFO',
      destinationIata: 'EWR',
      aircraftModel: 'Boeing 787-9 Dreamliner',
      terminal: 'Terminal 3',
      sourceLabel: 'Inferred from UA 512 schedule pattern',
    ),
    'CM209': InferredFlightSchedule(
      departureHourUtc: 6,
      departureMinuteUtc: 15,
      durationMinutes: 445,
      originIata: 'SFO',
      destinationIata: 'PTY',
      aircraftModel: 'Boeing 737 MAX 9',
      terminal: 'Intl T A',
      sourceLabel: 'Inferred from CM 209 schedule pattern',
    ),
    'AM669': InferredFlightSchedule(
      departureHourUtc: 7,
      departureMinuteUtc: 30,
      durationMinutes: 270,
      originIata: 'SFO',
      destinationIata: 'MEX',
      aircraftModel: 'Boeing 737 MAX 8',
      terminal: 'Intl T A',
      sourceLabel: 'Inferred from AM 669 schedule pattern',
    ),
  };

  /// Infers departure time, realistic block duration, and (when recognized)
  /// route/aircraft metadata from [airlineCode], [flightNumber], and optional
  /// [originIata] / [destinationIata].
  InferredFlightSchedule? infer({
    required String airlineCode,
    required String flightNumber,
    String? originIata,
    String? destinationIata,
  }) {
    final normalizedAirline = airlineCode.trim().toUpperCase();
    final normalizedNumber = flightNumber.trim().toUpperCase();
    final compactKey = '$normalizedAirline$normalizedNumber'
        .replaceAll(RegExp(r'\s+'), '');

    // 1. Exact known flight pattern match
    final known = _knownFlightPatterns[compactKey];
    if (known != null) {
      return known;
    }

    // 2. Route-based geodesic inference when origin & destination are known
    final origCode = originIata?.trim() ?? '';
    final destCode = destinationIata?.trim() ?? '';
    if (origCode.length >= 3 && destCode.length >= 3) {
      final origin = AirportDirectory.resolve(origCode);
      final dest = AirportDirectory.resolve(destCode);
      if (origin.countryCode != 'XX' && dest.countryCode != 'XX') {
        final miles = greatCircle.distanceMiles(
          GeoPoint.fromAirport(origin),
          GeoPoint.fromAirport(dest),
        );
        final durationMins = estimateBlockMinutes(miles);

        // Pick a realistic local departure window based on flight length & heading,
        // then convert to UTC using the origin's cached UTC offset.
        final eastboundLongHaul =
            miles > 3500 && (dest.longitude - origin.longitude) > 30;
        final localHour = eastboundLongHaul
            ? 19 // Red-eye / evening eastbound long-haul
            : (miles > 3500 ? 13 : 10);
        final offsetMins = origin.utcOffsetMinutes ?? 0;
        final totalUtcMins = (localHour * 60 - offsetMins) % 1440;
        final positiveUtcMins =
            totalUtcMins < 0 ? totalUtcMins + 1440 : totalUtcMins;

        return InferredFlightSchedule(
          departureHourUtc: positiveUtcMins ~/ 60,
          departureMinuteUtc: positiveUtcMins % 60,
          durationMinutes: durationMins,
          originIata: origin.iataCode,
          destinationIata: dest.iataCode,
          aircraftModel: miles > 3500 ? 'Widebody Jet' : 'Narrowbody Jet',
          sourceLabel: compactKey.isNotEmpty
              ? 'Estimated for $normalizedAirline $normalizedNumber (${miles.round()} mi)'
              : 'Estimated from ${origin.iataCode} → ${dest.iataCode} (${miles.round()} mi)',
        );
      }
    }

    return null;
  }

  /// Estimates block flight duration in minutes from great-circle distance.
  int estimateBlockMinutes(double distanceMiles) {
    if (distanceMiles <= 0) return 120;
    final cruiseHours =
        distanceMiles / (AviationConstants.defaultCruiseSpeedMph * 0.9);
    return (cruiseHours * 60).round() + 35;
  }
}
