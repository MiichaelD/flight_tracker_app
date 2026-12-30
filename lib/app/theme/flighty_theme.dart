import 'package:flutter/material.dart';

import '../../domain/models/operational_status.dart';

/// Immutable semantic color palette for Flight Tracker (Dark & Light themes).
class FlightyPalette {
  const FlightyPalette({
    required this.brightness,
    required this.canvas,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.borderSubtle,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentContainer,
    required this.green,
    required this.greenContainer,
    required this.amber,
    required this.amberContainer,
    required this.red,
    required this.redContainer,
  });

  final Brightness brightness;
  final Color canvas;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color borderSubtle;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color accentContainer;
  final Color green;
  final Color greenContainer;
  final Color amber;
  final Color amberContainer;
  final Color red;
  final Color redContainer;

  bool get isDark => brightness == Brightness.dark;

  static const FlightyPalette dark = FlightyPalette(
    brightness: Brightness.dark,
    canvas: Color(0xFF090C11),
    surface: Color(0xFF121722),
    surfaceElevated: Color(0xFF1A2232),
    border: Color(0xFF253044),
    borderSubtle: Color(0xFF1C2434),
    textPrimary: Color(0xFFF6F8FC),
    textSecondary: Color(0xFF96A3B8),
    textMuted: Color(0xFF66758F),
    accent: Color(0xFF38BDF8),
    accentContainer: Color(0xFF0E2A3B),
    green: Color(0xFF1AD587),
    greenContainer: Color(0xFF0D2E21),
    amber: Color(0xFFF7B23B),
    amberContainer: Color(0xFF32250D),
    red: Color(0xFFFF5468),
    redContainer: Color(0xFF38141B),
  );

  static const FlightyPalette light = FlightyPalette(
    brightness: Brightness.light,
    canvas: Color(0xFFF3F6FA),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFEAF0F7),
    border: Color(0xFFCFD9E6),
    borderSubtle: Color(0xFFE2E8F0),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    textMuted: Color(0xFF64748B),
    accent: Color(0xFF0284C7),
    accentContainer: Color(0xFFE0F2FE),
    green: Color(0xFF059669),
    greenContainer: Color(0xFFD1FAE5),
    amber: Color(0xFFD97706),
    amberContainer: Color(0xFFFEF3C7),
    red: Color(0xFFDC2626),
    redContainer: Color(0xFFFEE2E2),
  );
}

/// Flighty-inspired high-contrast Airport Departure Board visual tokens.
///
/// Automatically resolves against the active [FlightyPalette] (synchronized
/// with `Theme.of(context).brightness` in [FlightTrackerApp]) so every screen,
/// card, and bottom sheet adapts seamlessly between Light and Dark modes.
abstract final class FlightyColors {
  static FlightyPalette _active = FlightyPalette.dark;

  static FlightyPalette get active => _active;
  static bool get isDark => _active.isDark;

  static void applyBrightness(Brightness brightness) {
    _active = brightness == Brightness.light
        ? FlightyPalette.light
        : FlightyPalette.dark;
  }

  static Color get canvas => _active.canvas;
  static Color get surface => _active.surface;
  static Color get surfaceElevated => _active.surfaceElevated;
  static Color get border => _active.border;
  static Color get borderSubtle => _active.borderSubtle;

  static Color get textPrimary => _active.textPrimary;
  static Color get textSecondary => _active.textSecondary;
  static Color get textMuted => _active.textMuted;

  static Color get accent => _active.accent;
  static Color get accentContainer => _active.accentContainer;

  // "Pack, Wrap & Color" semantic hierarchy
  static Color get green => _active.green;
  static Color get greenContainer => _active.greenContainer;

  static Color get amber => _active.amber;
  static Color get amberContainer => _active.amberContainer;

  static Color get red => _active.red;
  static Color get redContainer => _active.redContainer;

  static Color foregroundFor(StatusSeverity severity) {
    switch (severity) {
      case StatusSeverity.onTime:
        return green;
      case StatusSeverity.warning:
        return amber;
      case StatusSeverity.critical:
        return red;
    }
  }

  static Color containerFor(StatusSeverity severity) {
    switch (severity) {
      case StatusSeverity.onTime:
        return greenContainer;
      case StatusSeverity.warning:
        return amberContainer;
      case StatusSeverity.critical:
        return redContainer;
    }
  }
}

/// Typographic styles enforcing tabular numerals (`tabular-nums`) for zero-jitter
/// countdowns, gate numbers, altitudes, and flight identifiers.
abstract final class FlightyTextStyles {
  static const List<FontFeature> tabularFeatures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static TextStyle get iataCode => TextStyle(
        fontSize: 36,
        fontWeight: FontWeight.w800,
        letterSpacing: -1.0,
        height: 1.0,
        color: FlightyColors.textPrimary,
        fontFeatures: tabularFeatures,
      );

  static TextStyle get iataCodeCompact => TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        height: 1.05,
        color: FlightyColors.textPrimary,
        fontFeatures: tabularFeatures,
      );

  static TextStyle get monoCaption => TextStyle(
        fontFamily: 'monospace',
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.7,
        color: FlightyColors.textMuted,
        fontFeatures: tabularFeatures,
      );

  static TextStyle get monoTelemetry => TextStyle(
        fontFamily: 'monospace',
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: FlightyColors.textPrimary,
        fontFeatures: tabularFeatures,
      );

  static TextStyle get monoPill => const TextStyle(
        fontFamily: 'monospace',
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
        fontFeatures: tabularFeatures,
      );
}

abstract final class FlightyTheme {
  static ThemeData dark() => _build(FlightyPalette.dark);

  static ThemeData light() => _build(FlightyPalette.light);

  static ThemeData _build(FlightyPalette palette) {
    final isDark = palette.isDark;
    return ThemeData(
      useMaterial3: true,
      brightness: palette.brightness,
      scaffoldBackgroundColor: palette.canvas,
      colorScheme: isDark
          ? ColorScheme.dark(
              surface: palette.surface,
              primary: palette.accent,
              secondary: palette.green,
              error: palette.red,
              onSurface: palette.textPrimary,
              onPrimary: palette.canvas,
            )
          : ColorScheme.light(
              surface: palette.surface,
              primary: palette.accent,
              secondary: palette.green,
              error: palette.red,
              onSurface: palette.textPrimary,
              onPrimary: Colors.white,
            ),
      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: palette.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surfaceElevated,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: palette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: palette.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: palette.accent, width: 1.5),
        ),
        labelStyle: TextStyle(color: palette.textSecondary),
        hintStyle: TextStyle(color: palette.textMuted),
      ),
      dividerColor: palette.borderSubtle,
    );
  }
}
