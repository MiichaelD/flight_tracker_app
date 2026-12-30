import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/data/airport_directory.dart';
import '../../core/math/geo_point.dart';
import '../../core/math/great_circle_engine.dart';
import '../../core/utils/flight_schedule_inferrer.dart';
import '../../domain/models/models.dart';

/// Result returned by [FlightEnrichmentService.enrichFlight] (M13).
class FlightEnrichmentResult {
  const FlightEnrichmentResult({
    required this.enrichedFlight,
    required this.sourceLabel,
    required this.updatedFields,
    this.foundLiveTelemetry = false,
  });

  final Flight enrichedFlight;
  final String sourceLabel;
  final List<String> updatedFields;
  final bool foundLiveTelemetry;

  bool get hasUpdates => updatedFields.isNotEmpty;
}

/// Multi-source flight enrichment engine (M13):
/// 1. **Optional AviationStack API key** (if user configured one in settings) —
///    actual departure/arrival times, terminal, gate, baggage belt, airline, aircraft/tail.
/// 2. **Keyless OpenSky Network ADS-B lookup** — matches live airborne callsign
///    (IATA → ICAO prefix + flight number) for live altitude, speed, heading, position.
/// 3. **Offline Smart Schedule/Fleet Fallback** — fills missing airline name,
///    aircraft model, and great-circle duration estimate when offline or unmapped.
class FlightEnrichmentService {
  FlightEnrichmentService({
    http.Client? httpClient,
    GreatCircleEngine greatCircle = const GreatCircleEngine(),
    DateTime Function()? clock,
  })  : _http = httpClient ?? http.Client(),
        _ownsClient = httpClient == null,
        _inferrer = FlightScheduleInferrer(greatCircle: greatCircle),
        _clock = clock ?? (() => DateTime.now().toUtc());

  final http.Client _http;
  final bool _ownsClient;
  final FlightScheduleInferrer _inferrer;
  final DateTime Function() _clock;

  /// Common IATA -> ICAO 3-letter airline callsign prefixes for ADS-B lookup.
  static const Map<String, String> iataToIcaoAirline = <String, String>{
    'AA': 'AAL',
    'AC': 'ACA',
    'AF': 'AFR',
    'AM': 'AMX',
    'AS': 'ASA',
    'AV': 'AVA',
    'BA': 'BAW',
    'B6': 'JBU',
    'CM': 'CMP',
    'DL': 'DAL',
    'EK': 'UAE',
    'F9': 'FFT',
    'IB': 'IBE',
    'JL': 'JAL',
    'KL': 'KLM',
    'LA': 'LAN',
    'LH': 'DLH',
    'LX': 'SWR',
    'NH': 'ANA',
    'NK': 'NKS',
    'QF': 'QFA',
    'QR': 'QTR',
    'SK': 'SAS',
    'SQ': 'SIA',
    'TK': 'THY',
    'UA': 'UAL',
    'VS': 'VIR',
    'WN': 'SWA',
  };

  /// Computes expected ICAO ATC callsign (e.g. `BA` + `286` -> `BAW286`).
  static String? buildIcaoCallsign(String airlineCode, String flightNumber) {
    final iata = airlineCode.trim().toUpperCase();
    final digits = flightNumber.replaceAll(RegExp(r'[^0-9]'), '');
    if (iata.isEmpty || iata == 'LOG' || digits.isEmpty) return null;
    final icao = iataToIcaoAirline[iata];
    if (icao == null) return null;
    return '$icao$digits';
  }

  /// Enriches [flight] using configured online provider + keyless ADS-B +
  /// offline fleet/schedule inference fallback.
  Future<FlightEnrichmentResult> enrichFlight(
    Flight flight, {
    String provider = 'opensky',
    String? apiKey,
  }) async {
    var current = flight;
    final updatedFields = <String>[];
    var sourceLabel = 'Offline Inference';
    var foundLiveAdsb = false;

    final hasRealNumber = current.airlineCode.toUpperCase() != 'LOG' &&
        current.flightNumber.trim().isNotEmpty;

    // 1. Optional AviationStack lookup when user supplied an API key
    if (hasRealNumber &&
        provider == 'aviationstack' &&
        apiKey != null &&
        apiKey.trim().isNotEmpty) {
      final apiEnriched = await _tryAviationStack(
        current,
        apiKey: apiKey.trim(),
        updatedFields: updatedFields,
      );
      if (apiEnriched != null) {
        current = apiEnriched;
        sourceLabel = 'AviationStack Live';
      }
    }

    // 2. Keyless OpenSky ADS-B telemetry lookup for active/recent flights
    if (hasRealNumber) {
      final callsign =
          buildIcaoCallsign(current.airlineCode, current.flightNumber);
      if (callsign != null) {
        final adsb = await _tryOpenSkyAdsb(
          current,
          callsign: callsign,
          updatedFields: updatedFields,
        );
        if (adsb != null) {
          current = adsb;
          foundLiveAdsb = true;
          sourceLabel = updatedFields.length > 1
              ? '$sourceLabel + OpenSky ADS-B'
              : 'OpenSky ADS-B';
        }
      }
    }

    // 3. Offline smart schedule/airline/fleet fallback for any missing details
    final inferred = _inferrer.infer(
      airlineCode: current.airlineCode,
      flightNumber: current.flightNumber,
      originIata: current.origin.iataCode,
      destinationIata: current.destination.iataCode,
    );
    if (inferred != null) {
      if (current.aircraft == null && inferred.aircraftModel != null) {
        current = current.copyWith(
          aircraft: Aircraft(
            model: inferred.aircraftModel!,
            cruiseSpeedMph: 540,
            cruiseAltitudeFt: 37000,
          ),
        );
        updatedFields.add('Aircraft');
      }
      if ((current.logistics.departureTerminal == null ||
              current.logistics.departureTerminal!.isEmpty) &&
          inferred.terminal != null) {
        current = current.copyWith(
          logistics: current.logistics.copyWith(
            departureTerminal: inferred.terminal,
          ),
        );
        updatedFields.add('Terminal');
      }
      if (current.origin.countryCode == 'XX' && inferred.originIata != null) {
        final resolved = AirportDirectory.resolve(inferred.originIata!);
        if (resolved.countryCode != 'XX') {
          current = current.copyWith(origin: resolved);
          updatedFields.add('Origin');
        }
      }
      if (current.destination.countryCode == 'XX' &&
          inferred.destinationIata != null) {
        final resolved = AirportDirectory.resolve(inferred.destinationIata!);
        if (resolved.countryCode != 'XX') {
          current = current.copyWith(destination: resolved);
          updatedFields.add('Destination');
        }
      }
    }

    return FlightEnrichmentResult(
      enrichedFlight: current,
      sourceLabel: sourceLabel,
      updatedFields: updatedFields,
      foundLiveTelemetry: foundLiveAdsb,
    );
  }

  Future<Flight?> _tryAviationStack(
    Flight flight, {
    required String apiKey,
    required List<String> updatedFields,
  }) async {
    try {
      final iataFlight =
          '${flight.airlineCode.toUpperCase()}${flight.flightNumber.replaceAll(RegExp(r'\s+'), '')}';
      final uri = Uri.https('api.aviationstack.com', '/v1/flights', <String, String>{
        'access_key': apiKey,
        'flight_iata': iataFlight,
        'limit': '1',
      });
      final resp = await _http.get(uri).timeout(const Duration(seconds: 8));
      if (resp.statusCode != 200) return null;

      final decoded = jsonDecode(resp.body);
      if (decoded is! Map<String, dynamic>) return null;
      final data = decoded['data'] as List<dynamic>?;
      if (data == null || data.isEmpty) return null;
      final record = data.first as Map<String, dynamic>;

      final airline = record['airline'] as Map<String, dynamic>?;
      final dep = record['departure'] as Map<String, dynamic>?;
      final arr = record['arrival'] as Map<String, dynamic>?;
      final aircraft = record['aircraft'] as Map<String, dynamic>?;

      var next = flight;
      final airlineName = airline?['name'] as String?;
      if (airlineName != null && airlineName.isNotEmpty) {
        next = next.copyWith(airlineName: airlineName);
        updatedFields.add('Airline');
      }

      DateTime? parseIso(Object? raw) =>
          raw is String ? DateTime.tryParse(raw)?.toUtc() : null;

      final estDep = parseIso(dep?['estimated']);
      final actDep = parseIso(dep?['actual']);
      final estArr = parseIso(arr?['estimated']);
      final actArr = parseIso(arr?['actual']);
      if (estDep != null || actDep != null || estArr != null || actArr != null) {
        next = next.copyWith(
          schedule: next.schedule.copyWith(
            estimatedDeparture: estDep ?? next.schedule.estimatedDeparture,
            actualDeparture: actDep ?? next.schedule.actualDeparture,
            estimatedArrival: estArr ?? next.schedule.estimatedArrival,
            actualArrival: actArr ?? next.schedule.actualArrival,
          ),
        );
        updatedFields.add('Times');
      }

      final depTerm = dep?['terminal'] as String?;
      final depGate = dep?['gate'] as String?;
      final arrTerm = arr?['terminal'] as String?;
      final arrGate = arr?['gate'] as String?;
      final baggage = arr?['baggage'] as String?;
      if (depTerm != null ||
          depGate != null ||
          arrTerm != null ||
          arrGate != null ||
          baggage != null) {
        next = next.copyWith(
          logistics: next.logistics.copyWith(
            departureTerminal: depTerm ?? next.logistics.departureTerminal,
            departureGate: depGate ?? next.logistics.departureGate,
            arrivalTerminal: arrTerm ?? next.logistics.arrivalTerminal,
            arrivalGate: arrGate ?? next.logistics.arrivalGate,
            baggageCarousel: baggage ?? next.logistics.baggageCarousel,
          ),
        );
        updatedFields.add('Gate & Baggage');
      }

      final reg = aircraft?['registration'] as String?;
      final icaoType = aircraft?['icao'] as String?;
      if (reg != null || icaoType != null) {
        next = next.copyWith(
          aircraft: (next.aircraft ?? Aircraft(model: icaoType ?? 'Commercial Jet'))
              .copyWith(
            tailNumber: reg ?? next.aircraft?.tailNumber,
            icaoTypeCode: icaoType ?? next.aircraft?.icaoTypeCode,
          ),
        );
        updatedFields.add('Aircraft/Tail');
      }

      final delayMins = (dep?['delay'] as num?)?.toInt();
      if (delayMins != null && delayMins > 0) {
        next = next.copyWith(
          status: next.status.copyWith(
            delayMinutes: delayMins,
            updatedAt: _clock(),
          ),
        );
        updatedFields.add('Delay ($delayMins m)');
      }
      return next;
    } catch (_) {
      return null;
    }
  }

  Future<Flight?> _tryOpenSkyAdsb(
    Flight flight, {
    required String callsign,
    required List<String> updatedFields,
  }) async {
    try {
      // Bound query around route midpoint box to keep payload tiny & fast.
      final orig = GeoPoint.fromAirport(flight.origin);
      final dest = GeoPoint.fromAirport(flight.destination);
      final queryParams = <String, String>{};
      if (flight.origin.countryCode != 'XX' &&
          flight.destination.countryCode != 'XX') {
        final minLat =
            (orig.latitude < dest.latitude ? orig.latitude : dest.latitude) - 5;
        final maxLat =
            (orig.latitude > dest.latitude ? orig.latitude : dest.latitude) + 5;
        final minLon =
            (orig.longitude < dest.longitude ? orig.longitude : dest.longitude) - 5;
        final maxLon =
            (orig.longitude > dest.longitude ? orig.longitude : dest.longitude) + 5;
        if ((maxLon - minLon).abs() < 120) {
          queryParams['lamin'] = minLat.clamp(-90.0, 90.0).toStringAsFixed(2);
          queryParams['lamax'] = maxLat.clamp(-90.0, 90.0).toStringAsFixed(2);
          queryParams['lomin'] = minLon.clamp(-180.0, 180.0).toStringAsFixed(2);
          queryParams['lomax'] = maxLon.clamp(-180.0, 180.0).toStringAsFixed(2);
        }
      }

      final uri = Uri.https('opensky-network.org', '/api/states/all', queryParams);
      final resp = await _http.get(uri).timeout(const Duration(seconds: 7));
      if (resp.statusCode != 200) return null;

      final decoded = jsonDecode(resp.body);
      if (decoded is! Map<String, dynamic>) return null;
      final states = decoded['states'] as List<dynamic>?;
      if (states == null) return null;

      for (final raw in states) {
        if (raw is! List || raw.length < 11) continue;
        final cs = (raw[1] as String?)?.trim().toUpperCase();
        if (cs != callsign) continue;

        final lon = (raw[5] as num?)?.toDouble();
        final lat = (raw[6] as num?)?.toDouble();
        final baroAltM = (raw[7] as num?)?.toDouble();
        final velocityMs = (raw[9] as num?)?.toDouble();
        final headingDeg = (raw[10] as num?)?.toDouble();
        final verticalRateMs =
            raw.length > 11 ? (raw[11] as num?)?.toDouble() : null;

        if (lat == null || lon == null) continue;

        final altFt = baroAltM != null ? baroAltM * 3.28084 : null;
        final speedMph = velocityMs != null ? velocityMs * 2.23694 : null;
        final vsFpm = verticalRateMs != null ? verticalRateMs * 196.85 : null;

        final totalMiles = _inferrer.greatCircle.distanceMiles(orig, dest);
        final remainingMiles = _inferrer.greatCircle.distanceMiles(
          GeoPoint(latitude: lat, longitude: lon),
          dest,
        );
        final progress = totalMiles > 0
            ? ((totalMiles - remainingMiles) / totalMiles).clamp(0.0, 1.0)
            : 0.5;

        updatedFields.add('Live ADS-B');
        return flight.copyWith(
          telemetry: Telemetry(
            latitude: lat,
            longitude: lon,
            progressFraction: progress,
            altitudeFt: altFt,
            groundSpeedMph: speedMph,
            headingDegrees: headingDeg,
            verticalRateFpm: vsFpm,
            distanceFlownMiles: (totalMiles - remainingMiles).clamp(0.0, totalMiles),
            distanceRemainingMiles: remainingMiles,
            isDeadReckoning: false,
            recordedAt: _clock(),
          ),
        );
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  void dispose() {
    if (_ownsClient) {
      _http.close();
    }
  }
}
