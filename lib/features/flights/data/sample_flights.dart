import '../../../core/math/geo_point.dart';
import '../../../core/math/great_circle_engine.dart';
import '../../../domain/models/models.dart';

/// Curated sample flights anchored relative to [referenceUtc] so the app
/// showcases live airborne dead-reckoning, upcoming gate tracking, and
/// completed Passport archival right out of the box.
abstract final class SampleFlights {
  static const Airport sfo = Airport(
    iataCode: 'SFO',
    icaoCode: 'KSFO',
    name: 'San Francisco International Airport',
    city: 'San Francisco',
    countryCode: 'US',
    latitude: 37.6213,
    longitude: -122.3790,
    timezoneId: 'America/Los_Angeles',
    utcOffsetMinutes: -480,
  );

  static const Airport lhr = Airport(
    iataCode: 'LHR',
    icaoCode: 'EGLL',
    name: 'London Heathrow Airport',
    city: 'London',
    countryCode: 'GB',
    latitude: 51.4700,
    longitude: -0.4543,
    timezoneId: 'Europe/London',
    utcOffsetMinutes: 0,
  );

  static const Airport nrt = Airport(
    iataCode: 'NRT',
    icaoCode: 'RJAA',
    name: 'Narita International Airport',
    city: 'Tokyo',
    countryCode: 'JP',
    latitude: 35.7720,
    longitude: 140.3929,
    timezoneId: 'Asia/Tokyo',
    utcOffsetMinutes: 540,
  );

  static const Airport jfk = Airport(
    iataCode: 'JFK',
    icaoCode: 'KJFK',
    name: 'John F. Kennedy International Airport',
    city: 'New York',
    countryCode: 'US',
    latitude: 40.6413,
    longitude: -73.7781,
    timezoneId: 'America/New_York',
    utcOffsetMinutes: -300,
  );

  static List<Flight> buildInitialFlights(DateTime referenceUtc) {
    const gc = GreatCircleEngine();
    final now = referenceUtc.toUtc();

    // 1. Live in-flight cruising (offline dead-reckoning active!)
    final baDep = now.subtract(const Duration(hours: 5, minutes: 30));
    final baArr = now.add(const Duration(hours: 4, minutes: 50));
    final ba286 = Flight(
      id: 'sample-ba-286',
      airlineCode: 'BA',
      flightNumber: '286',
      airlineName: 'British Airways',
      origin: sfo,
      destination: lhr,
      aircraft: const Aircraft(
        model: 'Airbus A350-1000',
        tailNumber: 'G-XWBA',
        icaoTypeCode: 'A35K',
        airlineCode: 'BA',
        airlineName: 'British Airways',
        cruiseSpeedMph: 560,
        cruiseAltitudeFt: 38000,
      ),
      schedule: FlightSchedule(
        scheduledDeparture: baDep,
        scheduledArrival: baArr,
        actualDeparture: baDep,
        estimatedArrival: baArr,
      ),
      logistics: AirportLogistics(
        departureTerminal: 'Intl T A',
        departureGate: 'A12',
        arrivalTerminal: 'Terminal 5',
        arrivalGate: '5B',
        boardingZone: 'Group 2',
        boardingStartsAt: baDep.subtract(const Duration(minutes: 50)),
        boardingEndsAt: baDep.subtract(const Duration(minutes: 15)),
        baggageCarousel: 'Belt 8',
        tsaWaitMinutes: 18,
        airportDriveMinutes: 42,
        checkInUrl: 'https://www.britishairways.com/check-in',
      ),
      status: OperationalStatus.forPhase(
        FlightPhase.inFlightCruising,
        updatedAt: now,
        delayRiskPercent: 12,
        rebookingAvailable: true,
      ),
      inboundAircraft: InboundAircraftInfo(
        inboundFlightDesignator: 'BA 285',
        originIata: 'LHR',
        tailNumber: 'G-XWBA',
        estimatedArrivalAt: baDep.subtract(const Duration(hours: 2)),
        minutesAway: 45,
      ),
      connection: const ConnectionInfo(
        connectingFlightDesignator: 'BA 308',
        destinationIata: 'CDG',
        departureTerminal: 'T3',
        departureGate: '22B',
        walkTimeMinutes: 14,
        minutesToBoarding: 38,
        isTightConnection: true,
      ),
      passenger: const PassengerInfo(
        seatNumber: '12A',
        cabinClass: 'Club Suite',
        confirmationCode: 'FLTY86',
      ),
      distanceMiles: gc.distanceMiles(
        GeoPoint.fromAirport(sfo),
        GeoPoint.fromAirport(lhr),
      ),
      routeWeatherSummary: 'Clear · Jetstream +45kt',
      destinationWeatherSummary: '14°C Light Clouds',
      createdAt: now.subtract(const Duration(days: 14)),
      updatedAt: now,
      syncVersion: VectorTimestamp(
        modifiedAtUtc: now,
        deviceId: 'local-seed',
        revision: 1,
      ),
    );

    // 2. Upcoming Trans-Pacific flight (Check-In Window)
    final jlDep = now.add(const Duration(hours: 18, minutes: 20));
    final jlArr = jlDep.add(const Duration(hours: 11, minutes: 10));
    final jl001 = Flight(
      id: 'sample-jl-001',
      airlineCode: 'JL',
      flightNumber: '001',
      airlineName: 'Japan Airlines',
      origin: sfo,
      destination: nrt,
      aircraft: const Aircraft(
        model: 'Boeing 777-300ER',
        tailNumber: 'JA734J',
        icaoTypeCode: 'B77W',
        airlineCode: 'JL',
        airlineName: 'Japan Airlines',
        cruiseSpeedMph: 555,
        cruiseAltitudeFt: 36000,
      ),
      schedule: FlightSchedule(
        scheduledDeparture: jlDep,
        scheduledArrival: jlArr,
      ),
      logistics: AirportLogistics(
        departureTerminal: 'Intl T A',
        departureGate: 'A7',
        arrivalTerminal: 'Terminal 2',
        arrivalGate: '62',
        boardingZone: 'Group 1',
        boardingStartsAt: jlDep.subtract(const Duration(minutes: 45)),
        baggageCarousel: 'Belt 14',
        tsaWaitMinutes: 15,
        airportDriveMinutes: 38,
        checkInUrl: 'https://www.jal.co.jp/en/',
      ),
      status: OperationalStatus.forPhase(
        FlightPhase.checkInWindow,
        updatedAt: now,
      ),
      passenger: const PassengerInfo(
        seatNumber: '5K',
        cabinClass: 'Business',
        confirmationCode: 'NRT77W',
      ),
      distanceMiles: gc.distanceMiles(
        GeoPoint.fromAirport(sfo),
        GeoPoint.fromAirport(nrt),
      ),
      routeWeatherSummary: 'Calm Pacific Ridge',
      destinationWeatherSummary: '19°C Clear',
      createdAt: now.subtract(const Duration(days: 10)),
      updatedAt: now,
      syncVersion: VectorTimestamp(
        modifiedAtUtc: now,
        deviceId: 'local-seed',
        revision: 1,
      ),
    );

    // 3. Upcoming transcontinental flight (At Gate)
    final uaDep = now.add(const Duration(minutes: 65));
    final uaArr = uaDep.add(const Duration(hours: 5, minutes: 25));
    final ua512 = Flight(
      id: 'sample-ua-512',
      airlineCode: 'UA',
      flightNumber: '512',
      airlineName: 'United Airlines',
      origin: sfo,
      destination: jfk,
      aircraft: const Aircraft(
        model: 'Boeing 787-9 Dreamliner',
        tailNumber: 'N29978',
        icaoTypeCode: 'B789',
        airlineCode: 'UA',
        airlineName: 'United Airlines',
        cruiseSpeedMph: 560,
        cruiseAltitudeFt: 39000,
      ),
      schedule: FlightSchedule(
        scheduledDeparture: uaDep,
        scheduledArrival: uaArr,
      ),
      logistics: AirportLogistics(
        departureTerminal: 'Terminal 3',
        departureGate: 'F14',
        arrivalTerminal: 'Terminal 7',
        arrivalGate: 'B22',
        boardingZone: 'Group 2',
        boardingStartsAt: uaDep.subtract(const Duration(minutes: 40)),
        baggageCarousel: 'Belt 4',
        tsaWaitMinutes: 22,
        airportDriveMinutes: 35,
      ),
      status: OperationalStatus.forPhase(
        FlightPhase.atGate,
        updatedAt: now,
      ),
      inboundAircraft: InboundAircraftInfo(
        inboundFlightDesignator: 'UA 511',
        originIata: 'JFK',
        tailNumber: 'N29978',
        minutesAway: 0,
      ),
      passenger: const PassengerInfo(
        seatNumber: '8A',
        cabinClass: 'Polaris',
        confirmationCode: 'SFOJFK',
      ),
      distanceMiles: gc.distanceMiles(
        GeoPoint.fromAirport(sfo),
        GeoPoint.fromAirport(jfk),
      ),
      routeWeatherSummary: 'Tailwind +30kt',
      destinationWeatherSummary: '6°C Clear',
      createdAt: now.subtract(const Duration(days: 5)),
      updatedAt: now,
      syncVersion: VectorTimestamp(
        modifiedAtUtc: now,
        deviceId: 'local-seed',
        revision: 1,
      ),
    );

    return <Flight>[ba286, ua512, jl001];
  }
}
