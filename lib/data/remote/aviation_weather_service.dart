import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import '../../core/math/geo_point.dart';
import '../../core/math/great_circle_engine.dart';
import '../../domain/models/airport.dart';

/// Inferred operational weather delay risk level.
enum WeatherDelayRisk {
  low,
  moderate,
  high;

  String get label {
    switch (this) {
      case WeatherDelayRisk.low:
        return 'Low';
      case WeatherDelayRisk.moderate:
        return 'Moderate';
      case WeatherDelayRisk.high:
        return 'High';
    }
  }
}

/// Aviation flight rules category inferred from visibility & conditions.
enum FlightCategory {
  vfr('VFR'),
  mvfr('MVFR'),
  ifr('IFR');

  const FlightCategory(this.code);
  final String code;
}

/// Current airport meteorological observation fetched from Open-Meteo
/// (keyless, CORS-friendly across Web, Android, and iOS).
class AirportWeather {
  const AirportWeather({
    required this.iataCode,
    required this.temperatureC,
    required this.windSpeedKmh,
    required this.windDirectionDeg,
    required this.weatherCode,
    required this.conditionLabel,
    required this.flightCategory,
    required this.observedAtUtc,
    this.visibilityMeters,
    this.precipitationMm = 0.0,
  });

  final String iataCode;
  final double temperatureC;
  final double windSpeedKmh;
  final double windDirectionDeg;
  final int weatherCode;
  final String conditionLabel;
  final FlightCategory flightCategory;
  final DateTime observedAtUtc;
  final double? visibilityMeters;
  final double precipitationMm;

  double get temperatureF => (temperatureC * 9.0 / 5.0) + 32.0;
  double get windSpeedKnots => windSpeedKmh * 0.539957;
  double get windSpeedMph => windSpeedKmh * 0.621371;

  String get compactSummary =>
      '${temperatureC.round()}°C · $conditionLabel · ${windSpeedKnots.round()}kt';
}

/// Combined origin + destination weather & route wind intelligence (M14).
class RouteWeatherReport {
  const RouteWeatherReport({
    required this.origin,
    required this.destination,
    required this.delayRisk,
    required this.delayReason,
    required this.estimatedTailwindMph,
    required this.fetchedAtUtc,
  });

  final AirportWeather origin;
  final AirportWeather destination;
  final WeatherDelayRisk delayRisk;
  final String delayReason;

  /// Positive = tailwind aiding the flight, negative = headwind slowing it.
  final double estimatedTailwindMph;
  final DateTime fetchedAtUtc;

  String get windImpactSummary {
    final absMph = estimatedTailwindMph.abs().round();
    if (absMph < 5) return 'Light crosswind';
    return estimatedTailwindMph >= 0
        ? '+$absMph mph tailwind'
        : '-$absMph mph headwind';
  }
}

/// Keyless aviation weather & route intelligence client powered by Open-Meteo
/// (works on Web, Android, and iOS with zero API key required).
class AviationWeatherService {
  AviationWeatherService({
    http.Client? httpClient,
    GreatCircleEngine greatCircle = const GreatCircleEngine(),
    DateTime Function()? clock,
  })  : _http = httpClient ?? http.Client(),
        _ownsClient = httpClient == null,
        _greatCircle = greatCircle,
        _clock = clock ?? (() => DateTime.now().toUtc());

  static const Duration cacheTtl = Duration(minutes: 15);

  final http.Client _http;
  final bool _ownsClient;
  final GreatCircleEngine _greatCircle;
  final DateTime Function() _clock;
  final Map<String, AirportWeather> _airportCache = <String, AirportWeather>{};

  Future<AirportWeather?> fetchAirportWeather(
    Airport airport, {
    bool forceRefresh = false,
  }) async {
    if (airport.countryCode == 'XX' ||
        (airport.latitude == 0.0 && airport.longitude == 0.0)) {
      return null;
    }

    final code = airport.iataCode.toUpperCase();
    final now = _clock();
    final cached = _airportCache[code];
    if (!forceRefresh &&
        cached != null &&
        now.difference(cached.observedAtUtc) < cacheTtl) {
      return cached;
    }

    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', <String, String>{
      'latitude': airport.latitude.toStringAsFixed(4),
      'longitude': airport.longitude.toStringAsFixed(4),
      'current':
          'temperature_2m,precipitation,weather_code,wind_speed_10m,wind_direction_10m',
      'hourly': 'visibility',
      'forecast_days': '1',
      'timezone': 'UTC',
    });

    final response =
        await _http.get(uri).timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) {
      return null;
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) return null;
    final current = decoded['current'] as Map<String, dynamic>?;
    if (current == null) return null;

    final tempC = (current['temperature_2m'] as num?)?.toDouble() ?? 18.0;
    final windKmh = (current['wind_speed_10m'] as num?)?.toDouble() ?? 0.0;
    final windDir = (current['wind_direction_10m'] as num?)?.toDouble() ?? 0.0;
    final wmo = (current['weather_code'] as num?)?.toInt() ?? 0;
    final precip = (current['precipitation'] as num?)?.toDouble() ?? 0.0;

    double? visibilityM;
    final hourly = decoded['hourly'] as Map<String, dynamic>?;
    final visList = hourly?['visibility'] as List<dynamic>?;
    if (visList != null && visList.isNotEmpty) {
      final idx = now.hour.clamp(0, visList.length - 1);
      visibilityM = (visList[idx] as num?)?.toDouble();
    }

    final weather = AirportWeather(
      iataCode: code,
      temperatureC: tempC,
      windSpeedKmh: windKmh,
      windDirectionDeg: windDir,
      weatherCode: wmo,
      conditionLabel: describeWmoCode(wmo),
      flightCategory: inferFlightCategory(wmo: wmo, visibilityMeters: visibilityM),
      observedAtUtc: now,
      visibilityMeters: visibilityM,
      precipitationMm: precip,
    );
    _airportCache[code] = weather;
    return weather;
  }

  /// Fetches both origin & destination weather in parallel and computes
  /// route wind component and inferred delay risk.
  Future<RouteWeatherReport?> fetchRouteWeather({
    required Airport origin,
    required Airport destination,
    bool forceRefresh = false,
  }) async {
    final results = await Future.wait<AirportWeather?>(<Future<AirportWeather?>>[
      fetchAirportWeather(origin, forceRefresh: forceRefresh),
      fetchAirportWeather(destination, forceRefresh: forceRefresh),
    ]);
    final origW = results[0];
    final destW = results[1];
    if (origW == null || destW == null) return null;

    final bearingDeg = _greatCircle.initialBearingDegrees(
      GeoPoint.fromAirport(origin),
      GeoPoint.fromAirport(destination),
    );
    // Estimate tailwind component from average surface wind projection.
    final origTail = _windAlongTrackMph(
      windSpeedMph: origW.windSpeedMph,
      windFromDeg: origW.windDirectionDeg,
      trackDeg: bearingDeg,
    );
    final destTail = _windAlongTrackMph(
      windSpeedMph: destW.windSpeedMph,
      windFromDeg: destW.windDirectionDeg,
      trackDeg: bearingDeg,
    );
    final avgTailwind = (origTail + destTail) / 2.0;

    final (risk, reason) = assessDelayRisk(origW, destW);

    return RouteWeatherReport(
      origin: origW,
      destination: destW,
      delayRisk: risk,
      delayReason: reason,
      estimatedTailwindMph: avgTailwind,
      fetchedAtUtc: _clock(),
    );
  }

  static double _windAlongTrackMph({
    required double windSpeedMph,
    required double windFromDeg,
    required double trackDeg,
  }) {
    // Wind blowing FROM windFromDeg travels TOWARD (windFromDeg + 180)°
    final windTowardRad = ((windFromDeg + 180.0) % 360.0) * math.pi / 180.0;
    final trackRad = trackDeg * math.pi / 180.0;
    return windSpeedMph * math.cos(windTowardRad - trackRad);
  }

  static FlightCategory inferFlightCategory({
    required int wmo,
    double? visibilityMeters,
  }) {
    if (visibilityMeters != null) {
      if (visibilityMeters < 4800) return FlightCategory.ifr;
      if (visibilityMeters < 8000) return FlightCategory.mvfr;
    }
    if (wmo >= 95 || wmo == 45 || wmo == 48 || wmo == 75 || wmo == 82) {
      return FlightCategory.ifr;
    }
    if (wmo >= 51) {
      return FlightCategory.mvfr;
    }
    return FlightCategory.vfr;
  }

  static (WeatherDelayRisk, String) assessDelayRisk(
    AirportWeather origin,
    AirportWeather dest,
  ) {
    final maxWindKt = math.max(origin.windSpeedKnots, dest.windSpeedKnots);
    final hasStorm = origin.weatherCode >= 95 || dest.weatherCode >= 95;
    final hasSnowOrIce =
        (origin.weatherCode >= 71 && origin.weatherCode <= 77) ||
            (dest.weatherCode >= 71 && dest.weatherCode <= 77) ||
            origin.weatherCode == 66 ||
            origin.weatherCode == 67 ||
            dest.weatherCode == 66 ||
            dest.weatherCode == 67;
    final hasIfr = origin.flightCategory == FlightCategory.ifr ||
        dest.flightCategory == FlightCategory.ifr;

    if (hasStorm) {
      return (WeatherDelayRisk.high, 'Thunderstorms near route airports');
    }
    if (hasSnowOrIce || maxWindKt >= 30) {
      return (
        WeatherDelayRisk.high,
        hasSnowOrIce
            ? 'Winter precipitation / de-icing risk'
            : 'Strong gusts (${maxWindKt.round()} kt)',
      );
    }
    if (hasIfr || maxWindKt >= 20) {
      return (
        WeatherDelayRisk.moderate,
        hasIfr
            ? 'Low visibility / IFR traffic flow'
            : 'Gusty winds (${maxWindKt.round()} kt)',
      );
    }
    return (WeatherDelayRisk.low, 'Clear / VFR weather along endpoints');
  }

  static String describeWmoCode(int code) {
    switch (code) {
      case 0:
        return 'Clear';
      case 1:
      case 2:
        return 'Partly Cloudy';
      case 3:
        return 'Overcast';
      case 45:
      case 48:
        return 'Fog';
      case 51:
      case 53:
      case 55:
      case 56:
      case 57:
        return 'Drizzle';
      case 61:
      case 63:
      case 65:
      case 80:
      case 81:
      case 82:
        return 'Rain';
      case 66:
      case 67:
        return 'Freezing Rain';
      case 71:
      case 73:
      case 75:
      case 77:
      case 85:
      case 86:
        return 'Snow';
      case 95:
      case 96:
      case 99:
        return 'Thunderstorm';
      default:
        return 'Fair';
    }
  }

  void dispose() {
    if (_ownsClient) {
      _http.close();
    }
  }
}
