import '../../domain/models/airport.dart';

/// Public IATA airport reference directory used for resolving airport codes,
/// coordinates, and timezones offline during flight entry and import.
abstract final class AirportDirectory {
  /// Common non-standard city/typo aliases mapped to canonical IATA airport codes.
  static const Map<String, String> commonAliases = <String, String>{
    'JKF': 'JFK',
    'PNX': 'PHX',
    'DWF': 'DFW',
    'ARL': 'ARN',
    'BAR': 'BCN',
    'LON': 'LHR',
    'NYC': 'JFK',
    'TYO': 'HND',
    'PAR': 'CDG',
    'SAO': 'GRU',
    'RIO': 'GIG',
    'BUE': 'EZE',
    'JUN': 'JNU',
  };

  /// Resolves an IATA code (or common alias) to a known [Airport], or returns
  /// a graceful fallback placeholder if the code is not in the offline catalog.
  static Airport resolve(String rawCode) {
    final normalized = normalizeCode(rawCode);
    return byIata[normalized] ??
        Airport(
          iataCode: normalized,
          name: '$normalized Airport',
          city: normalized,
          countryCode: 'XX',
          latitude: 0.0,
          longitude: 0.0,
          timezoneId: 'UTC',
        );
  }

  /// Normalizes a 3-letter airport code and maps known aliases/typos.
  static String normalizeCode(String rawCode) {
    final cleaned = rawCode.trim().toUpperCase();
    return commonAliases[cleaned] ?? cleaned;
  }

  /// Returns whether [rawCode] was normalized via [commonAliases].
  static bool isAlias(String rawCode) {
    return commonAliases.containsKey(rawCode.trim().toUpperCase());
  }

  static List<Airport> get allAirports {
    final list = byIata.values.toList()
      ..sort((a, b) => a.iataCode.compareTo(b.iataCode));
    return list;
  }

  /// Public reference catalog of major international & regional airports.
  static const Map<String, Airport> byIata = <String, Airport>{
    // United States & Canada
    'ATL': Airport(iataCode: 'ATL', icaoCode: 'KATL', name: 'Hartsfield-Jackson Atlanta Intl', city: 'Atlanta', countryCode: 'US', latitude: 33.6407, longitude: -84.4277, timezoneId: 'America/New_York', utcOffsetMinutes: -300),
    'BOS': Airport(iataCode: 'BOS', icaoCode: 'KBOS', name: 'Boston Logan Intl', city: 'Boston', countryCode: 'US', latitude: 42.3656, longitude: -71.0096, timezoneId: 'America/New_York', utcOffsetMinutes: -300),
    'DCA': Airport(iataCode: 'DCA', icaoCode: 'KDCA', name: 'Ronald Reagan Washington National', city: 'Washington, D.C.', countryCode: 'US', latitude: 38.8512, longitude: -77.0402, timezoneId: 'America/New_York', utcOffsetMinutes: -300),
    'DEN': Airport(iataCode: 'DEN', icaoCode: 'KDEN', name: 'Denver International Airport', city: 'Denver', countryCode: 'US', latitude: 39.8561, longitude: -104.6737, timezoneId: 'America/Denver', utcOffsetMinutes: -420),
    'DFW': Airport(iataCode: 'DFW', icaoCode: 'KDFW', name: 'Dallas/Fort Worth Intl', city: 'Dallas', countryCode: 'US', latitude: 32.8998, longitude: -97.0403, timezoneId: 'America/Chicago', utcOffsetMinutes: -360),
    'DTW': Airport(iataCode: 'DTW', icaoCode: 'KDTW', name: 'Detroit Metropolitan Airport', city: 'Detroit', countryCode: 'US', latitude: 42.2162, longitude: -83.3554, timezoneId: 'America/Detroit', utcOffsetMinutes: -300),
    'EWR': Airport(iataCode: 'EWR', icaoCode: 'KEWR', name: 'Newark Liberty Intl', city: 'Newark', countryCode: 'US', latitude: 40.6895, longitude: -74.1745, timezoneId: 'America/New_York', utcOffsetMinutes: -300),
    'HNL': Airport(iataCode: 'HNL', icaoCode: 'PHNL', name: 'Daniel K. Inouye Intl', city: 'Honolulu', countryCode: 'US', latitude: 21.3245, longitude: -157.9251, timezoneId: 'Pacific/Honolulu', utcOffsetMinutes: -600),
    'IAD': Airport(iataCode: 'IAD', icaoCode: 'KIAD', name: 'Washington Dulles Intl', city: 'Washington, D.C.', countryCode: 'US', latitude: 38.9531, longitude: -77.4565, timezoneId: 'America/New_York', utcOffsetMinutes: -300),
    'IAH': Airport(iataCode: 'IAH', icaoCode: 'KIAH', name: 'George Bush Intercontinental', city: 'Houston', countryCode: 'US', latitude: 29.9902, longitude: -95.3368, timezoneId: 'America/Chicago', utcOffsetMinutes: -360),
    'IPL': Airport(iataCode: 'IPL', icaoCode: 'KIPL', name: 'Imperial County Airport', city: 'Imperial', countryCode: 'US', latitude: 32.8342, longitude: -115.5787, timezoneId: 'America/Los_Angeles', utcOffsetMinutes: -480),
    'JFK': Airport(iataCode: 'JFK', icaoCode: 'KJFK', name: 'John F. Kennedy Intl', city: 'New York', countryCode: 'US', latitude: 40.6413, longitude: -73.7781, timezoneId: 'America/New_York', utcOffsetMinutes: -300),
    'JNU': Airport(iataCode: 'JNU', icaoCode: 'PAJN', name: 'Juneau International Airport', city: 'Juneau', countryCode: 'US', latitude: 58.3550, longitude: -134.5763, timezoneId: 'America/Juneau', utcOffsetMinutes: -540),
    'LAS': Airport(iataCode: 'LAS', icaoCode: 'KLAS', name: 'Harry Reid International Airport', city: 'Las Vegas', countryCode: 'US', latitude: 36.0840, longitude: -115.1537, timezoneId: 'America/Los_Angeles', utcOffsetMinutes: -480),
    'LAX': Airport(iataCode: 'LAX', icaoCode: 'KLAX', name: 'Los Angeles International Airport', city: 'Los Angeles', countryCode: 'US', latitude: 33.9416, longitude: -118.4085, timezoneId: 'America/Los_Angeles', utcOffsetMinutes: -480),
    'LGB': Airport(iataCode: 'LGB', icaoCode: 'KLGB', name: 'Long Beach Airport', city: 'Long Beach', countryCode: 'US', latitude: 33.8177, longitude: -118.1516, timezoneId: 'America/Los_Angeles', utcOffsetMinutes: -480),
    'MCI': Airport(iataCode: 'MCI', icaoCode: 'KMCI', name: 'Kansas City International Airport', city: 'Kansas City', countryCode: 'US', latitude: 39.2976, longitude: -94.7139, timezoneId: 'America/Chicago', utcOffsetMinutes: -360),
    'MIA': Airport(iataCode: 'MIA', icaoCode: 'KMIA', name: 'Miami International Airport', city: 'Miami', countryCode: 'US', latitude: 25.7959, longitude: -80.2870, timezoneId: 'America/New_York', utcOffsetMinutes: -300),
    'OAK': Airport(iataCode: 'OAK', icaoCode: 'KOAK', name: 'Oakland International Airport', city: 'Oakland', countryCode: 'US', latitude: 37.7126, longitude: -122.2197, timezoneId: 'America/Los_Angeles', utcOffsetMinutes: -480),
    'ORD': Airport(iataCode: 'ORD', icaoCode: 'KORD', name: "O'Hare International Airport", city: 'Chicago', countryCode: 'US', latitude: 41.9742, longitude: -87.9073, timezoneId: 'America/Chicago', utcOffsetMinutes: -360),
    'ORF': Airport(iataCode: 'ORF', icaoCode: 'KORF', name: 'Norfolk International Airport', city: 'Norfolk', countryCode: 'US', latitude: 36.8946, longitude: -76.2012, timezoneId: 'America/New_York', utcOffsetMinutes: -300),
    'PHX': Airport(iataCode: 'PHX', icaoCode: 'KPHX', name: 'Phoenix Sky Harbor Intl', city: 'Phoenix', countryCode: 'US', latitude: 33.4342, longitude: -112.0116, timezoneId: 'America/Phoenix', utcOffsetMinutes: -420),
    'SAN': Airport(iataCode: 'SAN', icaoCode: 'KSAN', name: 'San Diego International Airport', city: 'San Diego', countryCode: 'US', latitude: 32.7338, longitude: -117.1933, timezoneId: 'America/Los_Angeles', utcOffsetMinutes: -480),
    'SEA': Airport(iataCode: 'SEA', icaoCode: 'KSEA', name: 'Seattle-Tacoma Intl', city: 'Seattle', countryCode: 'US', latitude: 47.4502, longitude: -122.3088, timezoneId: 'America/Los_Angeles', utcOffsetMinutes: -480),
    'SFO': Airport(iataCode: 'SFO', icaoCode: 'KSFO', name: 'San Francisco International Airport', city: 'San Francisco', countryCode: 'US', latitude: 37.6213, longitude: -122.3790, timezoneId: 'America/Los_Angeles', utcOffsetMinutes: -480),
    'SJC': Airport(iataCode: 'SJC', icaoCode: 'KSJC', name: 'San Jose Mineta Intl', city: 'San Jose', countryCode: 'US', latitude: 37.3639, longitude: -121.9289, timezoneId: 'America/Los_Angeles', utcOffsetMinutes: -480),
    'SLC': Airport(iataCode: 'SLC', icaoCode: 'KSLC', name: 'Salt Lake City Intl', city: 'Salt Lake City', countryCode: 'US', latitude: 40.7899, longitude: -111.9791, timezoneId: 'America/Denver', utcOffsetMinutes: -420),
    'YUL': Airport(iataCode: 'YUL', icaoCode: 'CYUL', name: 'Montréal-Trudeau Intl', city: 'Montreal', countryCode: 'CA', latitude: 45.4706, longitude: -73.7408, timezoneId: 'America/Toronto', utcOffsetMinutes: -300),
    'YVR': Airport(iataCode: 'YVR', icaoCode: 'CYVR', name: 'Vancouver International Airport', city: 'Vancouver', countryCode: 'CA', latitude: 49.1967, longitude: -123.1815, timezoneId: 'America/Vancouver', utcOffsetMinutes: -480),
    'YYZ': Airport(iataCode: 'YYZ', icaoCode: 'CYYZ', name: 'Toronto Pearson Intl', city: 'Toronto', countryCode: 'CA', latitude: 43.6777, longitude: -79.6248, timezoneId: 'America/Toronto', utcOffsetMinutes: -300),

    // Mexico, Central America & Caribbean
    'BJX': Airport(iataCode: 'BJX', icaoCode: 'MMLO', name: 'Del Bajío International Airport', city: 'León', countryCode: 'MX', latitude: 20.9935, longitude: -101.4808, timezoneId: 'America/Mexico_City', utcOffsetMinutes: -360),
    'CUL': Airport(iataCode: 'CUL', icaoCode: 'MMCL', name: 'Culiacán International Airport', city: 'Culiacán', countryCode: 'MX', latitude: 24.7645, longitude: -107.4747, timezoneId: 'America/Mazatlan', utcOffsetMinutes: -420),
    'CUN': Airport(iataCode: 'CUN', icaoCode: 'MMUN', name: 'Cancún International Airport', city: 'Cancún', countryCode: 'MX', latitude: 21.0365, longitude: -86.8771, timezoneId: 'America/Cancun', utcOffsetMinutes: -300),
    'GDL': Airport(iataCode: 'GDL', icaoCode: 'MMGL', name: 'Guadalajara Intl Airport', city: 'Guadalajara', countryCode: 'MX', latitude: 20.5218, longitude: -103.3112, timezoneId: 'America/Mexico_City', utcOffsetMinutes: -360),
    'LAP': Airport(iataCode: 'LAP', icaoCode: 'MMLP', name: 'La Paz International Airport', city: 'La Paz', countryCode: 'MX', latitude: 24.0727, longitude: -110.3625, timezoneId: 'America/Mazatlan', utcOffsetMinutes: -420),
    'MEX': Airport(iataCode: 'MEX', icaoCode: 'MMMX', name: 'Mexico City Intl Airport', city: 'Mexico City', countryCode: 'MX', latitude: 19.4363, longitude: -99.0721, timezoneId: 'America/Mexico_City', utcOffsetMinutes: -360),
    'MGA': Airport(iataCode: 'MGA', icaoCode: 'MNMG', name: 'Augusto C. Sandino Intl', city: 'Managua', countryCode: 'NI', latitude: 12.1415, longitude: -86.1682, timezoneId: 'America/Managua', utcOffsetMinutes: -360),
    'MXL': Airport(iataCode: 'MXL', icaoCode: 'MMML', name: 'Mexicali International Airport', city: 'Mexicali', countryCode: 'MX', latitude: 32.6306, longitude: -115.2417, timezoneId: 'America/Tijuana', utcOffsetMinutes: -480),
    'OAX': Airport(iataCode: 'OAX', icaoCode: 'MMOX', name: 'Oaxaca International Airport', city: 'Oaxaca', countryCode: 'MX', latitude: 16.9999, longitude: -96.7266, timezoneId: 'America/Mexico_City', utcOffsetMinutes: -360),
    'PTY': Airport(iataCode: 'PTY', icaoCode: 'MPTO', name: 'Tocumen International Airport', city: 'Panama City', countryCode: 'PA', latitude: 9.0714, longitude: -79.3835, timezoneId: 'America/Panama', utcOffsetMinutes: -300),
    'PVR': Airport(iataCode: 'PVR', icaoCode: 'MMPR', name: 'Licenciado Gustavo Díaz Ordaz Intl', city: 'Puerto Vallarta', countryCode: 'MX', latitude: 20.6801, longitude: -105.2542, timezoneId: 'America/Mexico_City', utcOffsetMinutes: -360),
    'PXM': Airport(iataCode: 'PXM', icaoCode: 'MMPS', name: 'Puerto Escondido Intl Airport', city: 'Puerto Escondido', countryCode: 'MX', latitude: 15.8769, longitude: -97.0891, timezoneId: 'America/Mexico_City', utcOffsetMinutes: -360),
    'SAL': Airport(iataCode: 'SAL', icaoCode: 'MSLP', name: 'El Salvador International Airport', city: 'San Salvador', countryCode: 'SV', latitude: 13.4409, longitude: -89.0557, timezoneId: 'America/El_Salvador', utcOffsetMinutes: -360),
    'SJD': Airport(iataCode: 'SJD', icaoCode: 'MMSD', name: 'Los Cabos International Airport', city: 'San José del Cabo', countryCode: 'MX', latitude: 23.1518, longitude: -109.7210, timezoneId: 'America/Mazatlan', utcOffsetMinutes: -420),
    'SJO': Airport(iataCode: 'SJO', icaoCode: 'MROC', name: 'Juan Santamaría Intl Airport', city: 'San José', countryCode: 'CR', latitude: 9.9939, longitude: -84.2088, timezoneId: 'America/Costa_Rica', utcOffsetMinutes: -360),
    'TIJ': Airport(iataCode: 'TIJ', icaoCode: 'MMTJ', name: 'Tijuana International Airport', city: 'Tijuana', countryCode: 'MX', latitude: 32.5411, longitude: -116.9702, timezoneId: 'America/Tijuana', utcOffsetMinutes: -480),

    // South America
    'AEP': Airport(iataCode: 'AEP', icaoCode: 'SABE', name: 'Aeroparque Jorge Newbery', city: 'Buenos Aires', countryCode: 'AR', latitude: -34.5592, longitude: -58.4156, timezoneId: 'America/Argentina/Buenos_Aires', utcOffsetMinutes: -180),
    'BOG': Airport(iataCode: 'BOG', icaoCode: 'SKBO', name: 'El Dorado International Airport', city: 'Bogotá', countryCode: 'CO', latitude: 4.7016, longitude: -74.1469, timezoneId: 'America/Bogota', utcOffsetMinutes: -300),
    'CGH': Airport(iataCode: 'CGH', icaoCode: 'SBSP', name: 'São Paulo/Congonhas Airport', city: 'São Paulo', countryCode: 'BR', latitude: -23.6261, longitude: -46.6564, timezoneId: 'America/Sao_Paulo', utcOffsetMinutes: -180),
    'CUS': Airport(iataCode: 'CUS', icaoCode: 'SPZO', name: 'Alejandro Velasco Astete Intl', city: 'Cusco', countryCode: 'PE', latitude: -13.5357, longitude: -71.9388, timezoneId: 'America/Lima', utcOffsetMinutes: -300),
    'EZE': Airport(iataCode: 'EZE', icaoCode: 'SAEZ', name: 'Ministro Pistarini Intl Airport', city: 'Buenos Aires', countryCode: 'AR', latitude: -34.8222, longitude: -58.5358, timezoneId: 'America/Argentina/Buenos_Aires', utcOffsetMinutes: -180),
    'FLN': Airport(iataCode: 'FLN', icaoCode: 'SBFL', name: 'Hercílio Luz Intl Airport', city: 'Florianópolis', countryCode: 'BR', latitude: -27.6703, longitude: -48.5525, timezoneId: 'America/Sao_Paulo', utcOffsetMinutes: -180),
    'GIG': Airport(iataCode: 'GIG', icaoCode: 'SBGL', name: 'Rio de Janeiro/Galeão Intl', city: 'Rio de Janeiro', countryCode: 'BR', latitude: -22.8099, longitude: -43.2506, timezoneId: 'America/Sao_Paulo', utcOffsetMinutes: -180),
    'GRU': Airport(iataCode: 'GRU', icaoCode: 'SBGR', name: 'São Paulo/Guarulhos Intl', city: 'São Paulo', countryCode: 'BR', latitude: -23.4356, longitude: -46.4731, timezoneId: 'America/Sao_Paulo', utcOffsetMinutes: -180),
    'IGR': Airport(iataCode: 'IGR', icaoCode: 'SARI', name: 'Cataratas del Iguazú Intl', city: 'Puerto Iguazú', countryCode: 'AR', latitude: -25.7373, longitude: -54.4734, timezoneId: 'America/Argentina/Cordoba', utcOffsetMinutes: -180),
    'IGU': Airport(iataCode: 'IGU', icaoCode: 'SBFI', name: 'Foz do Iguaçu Intl Airport', city: 'Foz do Iguaçu', countryCode: 'BR', latitude: -25.5961, longitude: -54.4872, timezoneId: 'America/Sao_Paulo', utcOffsetMinutes: -180),
    'LIM': Airport(iataCode: 'LIM', icaoCode: 'SPJC', name: 'Jorge Chávez Intl Airport', city: 'Lima', countryCode: 'PE', latitude: -12.0219, longitude: -77.1143, timezoneId: 'America/Lima', utcOffsetMinutes: -300),
    'MDE': Airport(iataCode: 'MDE', icaoCode: 'SKRG', name: 'José María Córdova Intl', city: 'Medellín', countryCode: 'CO', latitude: 6.1645, longitude: -75.4231, timezoneId: 'America/Bogota', utcOffsetMinutes: -300),
    'SCL': Airport(iataCode: 'SCL', icaoCode: 'SCEL', name: 'Arturo Merino Benítez Intl', city: 'Santiago', countryCode: 'CL', latitude: -33.3930, longitude: -70.7858, timezoneId: 'America/Santiago', utcOffsetMinutes: -180),
    'SDU': Airport(iataCode: 'SDU', icaoCode: 'SBRJ', name: 'Santos Dumont Airport', city: 'Rio de Janeiro', countryCode: 'BR', latitude: -22.9105, longitude: -43.1631, timezoneId: 'America/Sao_Paulo', utcOffsetMinutes: -180),
    'SMR': Airport(iataCode: 'SMR', icaoCode: 'SKSM', name: 'Simón Bolívar Intl Airport', city: 'Santa Marta', countryCode: 'CO', latitude: 11.1196, longitude: -74.2306, timezoneId: 'America/Bogota', utcOffsetMinutes: -300),

    // Europe
    'AMS': Airport(iataCode: 'AMS', icaoCode: 'EHAM', name: 'Amsterdam Airport Schiphol', city: 'Amsterdam', countryCode: 'NL', latitude: 52.3105, longitude: 4.7683, timezoneId: 'Europe/Amsterdam', utcOffsetMinutes: 60),
    'ARN': Airport(iataCode: 'ARN', icaoCode: 'ESSA', name: 'Stockholm Arlanda Airport', city: 'Stockholm', countryCode: 'SE', latitude: 59.6519, longitude: 17.9186, timezoneId: 'Europe/Stockholm', utcOffsetMinutes: 60),
    'BCN': Airport(iataCode: 'BCN', icaoCode: 'LEBL', name: 'Josep Tarradellas Barcelona-El Prat', city: 'Barcelona', countryCode: 'ES', latitude: 41.2974, longitude: 2.0833, timezoneId: 'Europe/Madrid', utcOffsetMinutes: 60),
    'BRS': Airport(iataCode: 'BRS', icaoCode: 'EGGD', name: 'Bristol Airport', city: 'Bristol', countryCode: 'GB', latitude: 51.3827, longitude: -2.7191, timezoneId: 'Europe/London', utcOffsetMinutes: 0),
    'BUD': Airport(iataCode: 'BUD', icaoCode: 'LHBP', name: 'Budapest Ferenc Liszt Intl', city: 'Budapest', countryCode: 'HU', latitude: 47.4298, longitude: 19.2611, timezoneId: 'Europe/Budapest', utcOffsetMinutes: 60),
    'CDG': Airport(iataCode: 'CDG', icaoCode: 'LFPG', name: 'Paris Charles de Gaulle', city: 'Paris', countryCode: 'FR', latitude: 49.0097, longitude: 2.5479, timezoneId: 'Europe/Paris', utcOffsetMinutes: 60),
    'DUB': Airport(iataCode: 'DUB', icaoCode: 'EIDW', name: 'Dublin Airport', city: 'Dublin', countryCode: 'IE', latitude: 53.4264, longitude: -6.2499, timezoneId: 'Europe/Dublin', utcOffsetMinutes: 0),
    'FCO': Airport(iataCode: 'FCO', icaoCode: 'LIRF', name: 'Leonardo da Vinci-Fiumicino', city: 'Rome', countryCode: 'IT', latitude: 41.8003, longitude: 12.2389, timezoneId: 'Europe/Rome', utcOffsetMinutes: 60),
    'FRA': Airport(iataCode: 'FRA', icaoCode: 'EDDF', name: 'Frankfurt Airport', city: 'Frankfurt', countryCode: 'DE', latitude: 50.0379, longitude: 8.5622, timezoneId: 'Europe/Berlin', utcOffsetMinutes: 60),
    'HEL': Airport(iataCode: 'HEL', icaoCode: 'EFHK', name: 'Helsinki-Vantaa Airport', city: 'Helsinki', countryCode: 'FI', latitude: 60.3172, longitude: 24.9633, timezoneId: 'Europe/Helsinki', utcOffsetMinutes: 120),
    'IST': Airport(iataCode: 'IST', icaoCode: 'LTFM', name: 'Istanbul Airport', city: 'Istanbul', countryCode: 'TR', latitude: 41.2753, longitude: 28.7519, timezoneId: 'Europe/Istanbul', utcOffsetMinutes: 180),
    'KBP': Airport(iataCode: 'KBP', icaoCode: 'UKBB', name: 'Boryspil International Airport', city: 'Kyiv', countryCode: 'UA', latitude: 50.3450, longitude: 30.8947, timezoneId: 'Europe/Kyiv', utcOffsetMinutes: 120),
    'LGW': Airport(iataCode: 'LGW', icaoCode: 'EGKK', name: 'London Gatwick Airport', city: 'London', countryCode: 'GB', latitude: 51.1537, longitude: -0.1821, timezoneId: 'Europe/London', utcOffsetMinutes: 0),
    'LHR': Airport(iataCode: 'LHR', icaoCode: 'EGLL', name: 'London Heathrow Airport', city: 'London', countryCode: 'GB', latitude: 51.4700, longitude: -0.4543, timezoneId: 'Europe/London', utcOffsetMinutes: 0),
    'LIS': Airport(iataCode: 'LIS', icaoCode: 'LPPT', name: 'Humberto Delgado Airport', city: 'Lisbon', countryCode: 'PT', latitude: 38.7742, longitude: -9.1342, timezoneId: 'Europe/Lisbon', utcOffsetMinutes: 0),
    'MAD': Airport(iataCode: 'MAD', icaoCode: 'LEMD', name: 'Adolfo Suárez Madrid-Barajas', city: 'Madrid', countryCode: 'ES', latitude: 40.4983, longitude: -3.5676, timezoneId: 'Europe/Madrid', utcOffsetMinutes: 60),
    'MAN': Airport(iataCode: 'MAN', icaoCode: 'EGCC', name: 'Manchester Airport', city: 'Manchester', countryCode: 'GB', latitude: 53.3537, longitude: -2.2750, timezoneId: 'Europe/London', utcOffsetMinutes: 0),
    'MUC': Airport(iataCode: 'MUC', icaoCode: 'EDDM', name: 'Munich Airport', city: 'Munich', countryCode: 'DE', latitude: 48.3537, longitude: 11.7750, timezoneId: 'Europe/Berlin', utcOffsetMinutes: 60),
    'RIX': Airport(iataCode: 'RIX', icaoCode: 'EVRA', name: 'Riga International Airport', city: 'Riga', countryCode: 'LV', latitude: 56.9236, longitude: 23.9711, timezoneId: 'Europe/Riga', utcOffsetMinutes: 120),
    'ZRH': Airport(iataCode: 'ZRH', icaoCode: 'LSZH', name: 'Zurich Airport', city: 'Zurich', countryCode: 'CH', latitude: 47.4647, longitude: 8.5492, timezoneId: 'Europe/Zurich', utcOffsetMinutes: 60),

    // Middle East, Asia & Oceania
    'BEY': Airport(iataCode: 'BEY', icaoCode: 'OLBA', name: 'Beirut-Rafic Hariri Intl', city: 'Beirut', countryCode: 'LB', latitude: 33.8209, longitude: 35.4884, timezoneId: 'Asia/Beirut', utcOffsetMinutes: 120),
    'BKK': Airport(iataCode: 'BKK', icaoCode: 'VTBS', name: 'Suvarnabhumi Airport', city: 'Bangkok', countryCode: 'TH', latitude: 13.6900, longitude: 100.7501, timezoneId: 'Asia/Bangkok', utcOffsetMinutes: 420),
    'CEB': Airport(iataCode: 'CEB', icaoCode: 'RPVM', name: 'Mactan-Cebu Intl Airport', city: 'Cebu', countryCode: 'PH', latitude: 10.3075, longitude: 123.9794, timezoneId: 'Asia/Manila', utcOffsetMinutes: 480),
    'CMB': Airport(iataCode: 'CMB', icaoCode: 'VCBI', name: 'Bandaranaike Intl Airport', city: 'Colombo', countryCode: 'LK', latitude: 7.1808, longitude: 79.8841, timezoneId: 'Asia/Colombo', utcOffsetMinutes: 330),
    'DMK': Airport(iataCode: 'DMK', icaoCode: 'VTBD', name: 'Don Mueang Intl Airport', city: 'Bangkok', countryCode: 'TH', latitude: 13.9126, longitude: 100.6067, timezoneId: 'Asia/Bangkok', utcOffsetMinutes: 420),
    'DOH': Airport(iataCode: 'DOH', icaoCode: 'OTHH', name: 'Hamad International Airport', city: 'Doha', countryCode: 'QA', latitude: 25.2731, longitude: 51.6081, timezoneId: 'Asia/Qatar', utcOffsetMinutes: 180),
    'DXB': Airport(iataCode: 'DXB', icaoCode: 'OMDB', name: 'Dubai International Airport', city: 'Dubai', countryCode: 'AE', latitude: 25.2532, longitude: 55.3657, timezoneId: 'Asia/Dubai', utcOffsetMinutes: 240),
    'HKG': Airport(iataCode: 'HKG', icaoCode: 'VHHH', name: 'Hong Kong Intl Airport', city: 'Hong Kong', countryCode: 'HK', latitude: 22.3080, longitude: 113.9185, timezoneId: 'Asia/Hong_Kong', utcOffsetMinutes: 480),
    'HKT': Airport(iataCode: 'HKT', icaoCode: 'VTSP', name: 'Phuket International Airport', city: 'Phuket', countryCode: 'TH', latitude: 8.1132, longitude: 98.3169, timezoneId: 'Asia/Bangkok', utcOffsetMinutes: 420),
    'HND': Airport(iataCode: 'HND', icaoCode: 'RJTT', name: 'Tokyo Haneda Airport', city: 'Tokyo', countryCode: 'JP', latitude: 35.5494, longitude: 139.7798, timezoneId: 'Asia/Tokyo', utcOffsetMinutes: 540),
    'ICN': Airport(iataCode: 'ICN', icaoCode: 'RKSI', name: 'Incheon International Airport', city: 'Seoul', countryCode: 'KR', latitude: 37.4602, longitude: 126.4407, timezoneId: 'Asia/Seoul', utcOffsetMinutes: 540),
    'KUL': Airport(iataCode: 'KUL', icaoCode: 'WMKK', name: 'Kuala Lumpur Intl Airport', city: 'Kuala Lumpur', countryCode: 'MY', latitude: 2.7456, longitude: 101.7099, timezoneId: 'Asia/Kuala_Lumpur', utcOffsetMinutes: 480),
    'NRT': Airport(iataCode: 'NRT', icaoCode: 'RJAA', name: 'Narita International Airport', city: 'Tokyo', countryCode: 'JP', latitude: 35.7720, longitude: 140.3929, timezoneId: 'Asia/Tokyo', utcOffsetMinutes: 540),
    'SIN': Airport(iataCode: 'SIN', icaoCode: 'WSSS', name: 'Singapore Changi Airport', city: 'Singapore', countryCode: 'SG', latitude: 1.3644, longitude: 103.9915, timezoneId: 'Asia/Singapore', utcOffsetMinutes: 480),
    'SYD': Airport(iataCode: 'SYD', icaoCode: 'YSSY', name: 'Sydney Kingsford Smith', city: 'Sydney', countryCode: 'AU', latitude: -33.9399, longitude: 151.1753, timezoneId: 'Australia/Sydney', utcOffsetMinutes: 660),
    'TPE': Airport(iataCode: 'TPE', icaoCode: 'RCTP', name: 'Taiwan Taoyuan Intl', city: 'Taipei', countryCode: 'TW', latitude: 25.0797, longitude: 121.2342, timezoneId: 'Asia/Taipei', utcOffsetMinutes: 480),
  };
}
