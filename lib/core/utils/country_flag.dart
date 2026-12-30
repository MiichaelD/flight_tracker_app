/// Converts a 2-letter ISO 3166-1 alpha-2 country code (e.g. `US`, `PA`, `GB`)
/// into its Unicode regional indicator flag emoji (`🇺🇸`, `🇵🇦`, `🇬🇧`).
///
/// Returns an empty string for unknown (`XX`) or invalid codes.
String countryFlagEmoji(String? isoCountryCode) {
  if (isoCountryCode == null) return '';
  final code = isoCountryCode.trim().toUpperCase();
  if (code.length != 2 || code == 'XX') return '';

  final first = code.codeUnitAt(0);
  final second = code.codeUnitAt(1);
  if (first < 0x41 || first > 0x5A || second < 0x41 || second > 0x5A) {
    return '';
  }

  const regionalIndicatorBase = 0x1F1E6;
  return String.fromCharCodes(<int>[
    regionalIndicatorBase + (first - 0x41),
    regionalIndicatorBase + (second - 0x41),
  ]);
}
