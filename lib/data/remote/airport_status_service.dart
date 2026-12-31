import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

import '../../domain/models/airport.dart';
import 'aviation_weather_service.dart';

/// Live operational status severity for an airport (M16).
enum AirportStatusLevel {
  normal,
  delays,
  disrupted;

  int get severityRank {
    switch (this) {
      case AirportStatusLevel.disrupted:
        return 3;
      case AirportStatusLevel.delays:
        return 2;
      case AirportStatusLevel.normal:
        return 1;
    }
  }
}

/// Authoritative keyless data source behind an [AirportStatusInfo].
enum AirportStatusSource {
  faaNas,
  openMeteo,
}

/// Region filter categories for the M16 Airports Status sheet.
enum AirportRegion {
  all,
  favorites,
  northAmerica,
  latinAmerica,
  europe,
  asiaPacific;

  static const Set<String> _northAmericaCountries = <String>{'US', 'CA'};
  static const Set<String> _latinAmericaCountries = <String>{
    'MX',
    'PA',
    'CR',
    'SV',
    'NI',
    'GT',
    'HN',
    'BZ',
    'CO',
    'PE',
    'CL',
    'AR',
    'BR',
    'EC',
    'UY',
    'PY',
    'BO',
    'VE',
    'DO',
    'CU',
    'JM',
    'PR',
  };
  static const Set<String> _europeCountries = <String>{
    'GB',
    'IE',
    'FR',
    'DE',
    'ES',
    'PT',
    'IT',
    'NL',
    'BE',
    'CH',
    'AT',
    'SE',
    'NO',
    'DK',
    'FI',
    'IS',
    'PL',
    'CZ',
    'HU',
    'RO',
    'GR',
    'TR',
    'UA',
    'LV',
    'LT',
    'EE',
    'HR',
  };

  static AirportRegion classify(Airport airport) {
    final cc = airport.countryCode.trim().toUpperCase();
    if (_northAmericaCountries.contains(cc)) return AirportRegion.northAmerica;
    if (_latinAmericaCountries.contains(cc)) return AirportRegion.latinAmerica;
    if (_europeCountries.contains(cc)) return AirportRegion.europe;
    if (cc.isNotEmpty && cc != 'XX') return AirportRegion.asiaPacific;

    // Coordinate fallback for custom airports
    if (airport.longitude < -30) {
      return airport.latitude >= 24
          ? AirportRegion.northAmerica
          : AirportRegion.latinAmerica;
    }
    if (airport.longitude < 45 && airport.latitude >= 34) {
      return AirportRegion.europe;
    }
    return AirportRegion.asiaPacific;
  }
}

/// Live airport operational & aviation delay status (M16).
class AirportStatusInfo {
  const AirportStatusInfo({
    required this.iataCode,
    required this.level,
    required this.headline,
    required this.detail,
    required this.source,
    required this.updatedAtUtc,
    this.avgDelayMinutes,
    this.temperatureC,
    this.windKnots,
    this.flightCategory,
  });

  final String iataCode;
  final AirportStatusLevel level;
  final String headline;
  final String detail;
  final AirportStatusSource source;
  final DateTime updatedAtUtc;
  final int? avgDelayMinutes;
  final double? temperatureC;
  final double? windKnots;
  final FlightCategory? flightCategory;
}

/// Combined fetch result for live airport statuses.
class AirportStatusFetchResult {
  const AirportStatusFetchResult({
    required this.statusesByIata,
    required this.faaFeedSucceeded,
    required this.fetchedAtUtc,
  });

  final Map<String, AirportStatusInfo> statusesByIata;
  final bool faaFeedSucceeded;
  final DateTime fetchedAtUtc;
}

/// Keyless Airport Status client combining:
/// 1. Official US FAA NAS Status XML feed (`nasstatus.faa.gov/api/airport-status-information`)
///    for Ground Stops, Ground Delays, Arrival/Departure Delays, and Closures.
/// 2. Keyless Open-Meteo aviation weather delay-risk fallback for global
///    airports (and US airports when FAA has no active event or is unreachable).
class AirportStatusService {
  AirportStatusService({
    http.Client? httpClient,
    AviationWeatherService? weatherService,
    DateTime Function()? clock,
  })  : _http = httpClient ?? http.Client(),
        _ownsClient = httpClient == null,
        _weatherService = weatherService ?? AviationWeatherService(),
        _ownsWeather = weatherService == null,
        _clock = clock ?? (() => DateTime.now().toUtc());

  static final Uri faaNasStatusUri =
      Uri.https('nasstatus.faa.gov', '/api/airport-status-information');

  final http.Client _http;
  final bool _ownsClient;
  final AviationWeatherService _weatherService;
  final bool _ownsWeather;
  final DateTime Function() _clock;

  /// Fetches and parses live US FAA NAS Ground Stops, Ground Delays,
  /// Arrival/Departure delays, and Airport Closures.
  Future<Map<String, AirportStatusInfo>?> fetchFaaNasStatuses() async {
    try {
      final response = await _http
          .get(
            faaNasStatusUri,
            headers: const <String, String>{
              'Accept': 'application/xml, text/xml, */*',
            },
          )
          .timeout(const Duration(seconds: 7));
      if (response.statusCode != 200 || response.body.trim().isEmpty) {
        return null;
      }
      return parseFaaNasXml(response.body, _clock());
    } catch (_) {
      return null;
    }
  }

  /// Pure XML parser for FAA NAS `airport-status-information` payloads.
  static Map<String, AirportStatusInfo> parseFaaNasXml(
    String xmlBody,
    DateTime nowUtc,
  ) {
    final results = <String, AirportStatusInfo>{};
    final XmlDocument doc;
    try {
      doc = XmlDocument.parse(xmlBody);
    } catch (_) {
      return results;
    }

    void upsertHigherSeverity(AirportStatusInfo candidate) {
      final existing = results[candidate.iataCode];
      if (existing == null ||
          candidate.level.severityRank >= existing.level.severityRank) {
        results[candidate.iataCode] = candidate;
      }
    }

    String textOf(XmlElement parent, String tag) {
      for (final child in parent.childElements) {
        if (child.name.local.toLowerCase() == tag.toLowerCase()) {
          return child.innerText.trim();
        }
      }
      return '';
    }

    // 1. Ground Stops (Red / Disrupted)
    for (final prog in doc.findAllElements('Program')) {
      final iata = textOf(prog, 'ARPT').toUpperCase();
      if (iata.length != 3) continue;
      final reason = textOf(prog, 'Reason');
      final endTime = textOf(prog, 'End_Time');
      final detail = <String>[
        if (reason.isNotEmpty) reason,
        if (endTime.isNotEmpty) 'Until $endTime',
      ].join(' · ');
      upsertHigherSeverity(
        AirportStatusInfo(
          iataCode: iata,
          level: AirportStatusLevel.disrupted,
          headline: 'Ground Stop',
          detail: detail.isNotEmpty ? detail : 'FAA Ground Stop active',
          source: AirportStatusSource.faaNas,
          updatedAtUtc: nowUtc,
        ),
      );
    }

    // 2. Ground Delay Programs (Amber, or Red if average >= 45 min)
    for (final gd in doc.findAllElements('Ground_Delay')) {
      final iata = textOf(gd, 'ARPT').toUpperCase();
      if (iata.length != 3) continue;
      final reason = textOf(gd, 'Reason');
      final avgRaw = textOf(gd, 'Avg');
      final avgMins = parseDurationMinutes(avgRaw);
      final isSevere = (avgMins ?? 0) >= 45;
      final headline = avgRaw.isNotEmpty
          ? 'Ground Delay · Avg $avgRaw'
          : 'Ground Delay';
      upsertHigherSeverity(
        AirportStatusInfo(
          iataCode: iata,
          level: isSevere
              ? AirportStatusLevel.disrupted
              : AirportStatusLevel.delays,
          headline: headline,
          detail: reason.isNotEmpty ? reason : 'FAA Ground Delay Program',
          source: AirportStatusSource.faaNas,
          updatedAtUtc: nowUtc,
          avgDelayMinutes: avgMins,
        ),
      );
    }

    // 3. General Arrival / Departure Delays
    for (final delay in doc.findAllElements('Delay')) {
      final iata = textOf(delay, 'ARPT').toUpperCase();
      if (iata.length != 3) continue;
      final reason = textOf(delay, 'Reason');
      final arrDep = delay.findElements('Arrival_Departure').firstOrNull;
      final type = arrDep?.getAttribute('Type') ?? 'Flight';
      final minStr = arrDep != null ? textOf(arrDep, 'Min') : '';
      final maxStr = arrDep != null ? textOf(arrDep, 'Max') : '';
      final maxMins = parseDurationMinutes(maxStr) ?? parseDurationMinutes(minStr);
      final isSevere = (maxMins ?? 0) >= 60;
      final rangeLabel = (minStr.isNotEmpty && maxStr.isNotEmpty)
          ? '$minStr–$maxStr'
          : (maxStr.isNotEmpty ? maxStr : minStr);
      final headline = rangeLabel.isNotEmpty
          ? '$type Delay · $rangeLabel'
          : '$type Delays';
      upsertHigherSeverity(
        AirportStatusInfo(
          iataCode: iata,
          level: isSevere
              ? AirportStatusLevel.disrupted
              : AirportStatusLevel.delays,
          headline: headline,
          detail: reason.isNotEmpty ? reason : 'FAA NAS delay advisory',
          source: AirportStatusSource.faaNas,
          updatedAtUtc: nowUtc,
          avgDelayMinutes: maxMins,
        ),
      );
    }

    // 4. Airport Closures (Red / Disrupted)
    for (final closureList in doc.findAllElements('Airport_Closure_List')) {
      for (final airportEl in closureList.findElements('Airport')) {
        final iata = textOf(airportEl, 'ARPT').toUpperCase();
        if (iata.length != 3) continue;
        final reason = textOf(airportEl, 'Reason');
        final reopen = textOf(airportEl, 'Reopen');
        final detail = <String>[
          if (reason.isNotEmpty) reason,
          if (reopen.isNotEmpty) 'Reopen $reopen',
        ].join(' · ');
        upsertHigherSeverity(
          AirportStatusInfo(
            iataCode: iata,
            level: AirportStatusLevel.disrupted,
            headline: 'Airport Closure',
            detail: detail.isNotEmpty ? detail : 'FAA Closure advisory',
            source: AirportStatusSource.faaNas,
            updatedAtUtc: nowUtc,
          ),
        );
      }
    }

    return results;
  }

  /// Parses FAA delay duration strings like `"45 minutes"`, `"1 hour and 15 minutes"`,
  /// or `"2 hours"`.
  static int? parseDurationMinutes(String raw) {
    final cleaned = raw.trim().toLowerCase();
    if (cleaned.isEmpty) return null;
    var total = 0;
    final hrMatch = RegExp(r'(\d+)\s*hour').firstMatch(cleaned);
    if (hrMatch != null) {
      total += (int.tryParse(hrMatch.group(1)!) ?? 0) * 60;
    }
    final minMatch = RegExp(r'(\d+)\s*min').firstMatch(cleaned);
    if (minMatch != null) {
      total += int.tryParse(minMatch.group(1)!) ?? 0;
    }
    if (total > 0) return total;
    return int.tryParse(cleaned);
  }

  /// Converts a keyless Open-Meteo [AirportWeather] observation into a Green /
  /// Amber / Red [AirportStatusInfo].
  static AirportStatusInfo buildStatusFromWeather(AirportWeather weather) {
    final wmo = weather.weatherCode;
    final windKt = weather.windSpeedKnots;
    final hasStorm = wmo >= 95;
    final hasSnowOrIce =
        (wmo >= 71 && wmo <= 77) || wmo == 66 || wmo == 67;
    final isIfr = weather.flightCategory == FlightCategory.ifr;

    final AirportStatusLevel level;
    final String headline;

    if (hasStorm) {
      level = AirportStatusLevel.disrupted;
      headline = 'Thunderstorms';
    } else if (hasSnowOrIce || windKt >= 30) {
      level = AirportStatusLevel.disrupted;
      headline = hasSnowOrIce
          ? 'Winter Weather / De-Icing'
          : 'High Winds (${windKt.round()} kt)';
    } else if (isIfr || windKt >= 20) {
      level = AirportStatusLevel.delays;
      headline = isIfr
          ? 'IFR · Low Visibility'
          : 'Gusty Winds (${windKt.round()} kt)';
    } else {
      level = AirportStatusLevel.normal;
      headline = '${weather.flightCategory.code} · Normal';
    }

    return AirportStatusInfo(
      iataCode: weather.iataCode.toUpperCase(),
      level: level,
      headline: headline,
      detail: weather.compactSummary,
      source: AirportStatusSource.openMeteo,
      updatedAtUtc: weather.observedAtUtc,
      temperatureC: weather.temperatureC,
      windKnots: windKt,
      flightCategory: weather.flightCategory,
    );
  }

  /// Fetches FAA NAS statuses plus keyless Open-Meteo aviation weather risk
  /// for the requested [airports] in bounded parallel batches.
  Future<AirportStatusFetchResult> fetchAirportStatuses(
    Iterable<Airport> airports, {
    bool forceRefresh = false,
  }) async {
    final now = _clock();
    final faaMap = await fetchFaaNasStatuses();
    final faaSucceeded = faaMap != null;
    final combined = <String, AirportStatusInfo>{
      ...?faaMap,
    };

    // Fetch Open-Meteo fallback for requested airports not already flagged by FAA
    final toFetch = <Airport>[];
    final seen = <String>{};
    for (final airport in airports) {
      final code = airport.iataCode.toUpperCase();
      if (airport.countryCode == 'XX' || !seen.add(code)) continue;
      if (!combined.containsKey(code)) {
        toFetch.add(airport);
      }
    }

    const batchSize = 6;
    for (var i = 0; i < toFetch.length; i += batchSize) {
      final end = (i + batchSize) > toFetch.length ? toFetch.length : i + batchSize;
      final batch = toFetch.sublist(i, end);
      final weatherResults = await Future.wait<AirportWeather?>(
        batch.map((airport) async {
          try {
            return await _weatherService.fetchAirportWeather(
              airport,
              forceRefresh: forceRefresh,
            );
          } catch (_) {
            return null;
          }
        }),
      );

      for (final w in weatherResults) {
        if (w == null) continue;
        final code = w.iataCode.toUpperCase();
        if (!combined.containsKey(code)) {
          combined[code] = buildStatusFromWeather(w);
        }
      }
    }

    return AirportStatusFetchResult(
      statusesByIata: combined,
      faaFeedSucceeded: faaSucceeded,
      fetchedAtUtc: now,
    );
  }

  void dispose() {
    if (_ownsClient) _http.close();
    if (_ownsWeather) _weatherService.dispose();
  }
}
