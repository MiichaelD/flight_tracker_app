import 'dart:ui';

import 'package:flutter/material.dart';

import '../../domain/models/operational_status.dart';

/// Flighty-inspired high-contrast Airport Departure Board visual tokens.
abstract final class FlightyColors {
  static const Color canvas = Color(0xFF090C11);
  static const Color surface = Color(0xFF121722);
  static const Color surfaceElevated = Color(0xFF1A2232);
  static const Color border = Color(0xFF253044);
  static const Color borderSubtle = Color(0xFF1C2434);

  static const Color textPrimary = Color(0xFFF6F8FC);
  static const Color textSecondary = Color(0xFF96A3B8);
  static const Color textMuted = Color(0xFF66758F);

  static const Color accent = Color(0xFF38BDF8);
  static const Color accentContainer = Color(0xFF0E2A3B);

  // "Pack, Wrap & Color" semantic hierarchy
  static const Color green = Color(0xFF1AD587);
  static const Color greenContainer = Color(0xFF0D2E21);

  static const Color amber = Color(0xFFF7B23B);
  static const Color amberContainer = Color(0xFF32250D);

  static const Color red = Color(0xFFFF5468);
  static const Color redContainer = Color(0xFF38141B);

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

  static const TextStyle iataCode = TextStyle(
    fontSize: 36,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.0,
    height: 1.0,
    color: FlightyColors.textPrimary,
    fontFeatures: tabularFeatures,
  );

  static const TextStyle iataCodeCompact = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.4,
    height: 1.05,
    color: FlightyColors.textPrimary,
    fontFeatures: tabularFeatures,
  );

  static const TextStyle monoCaption = TextStyle(
    fontFamily: 'monospace',
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.7,
    color: FlightyColors.textMuted,
    fontFeatures: tabularFeatures,
  );

  static const TextStyle monoTelemetry = TextStyle(
    fontFamily: 'monospace',
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: FlightyColors.textPrimary,
    fontFeatures: tabularFeatures,
  );

  static const TextStyle monoPill = TextStyle(
    fontFamily: 'monospace',
    fontSize: 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.2,
    fontFeatures: tabularFeatures,
  );
}

abstract final class FlightyTheme {
  static ThemeData dark() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: FlightyColors.canvas,
      colorScheme: const ColorScheme.dark(
        surface: FlightyColors.surface,
        primary: FlightyColors.accent,
        secondary: FlightyColors.green,
        error: FlightyColors.red,
        onSurface: FlightyColors.textPrimary,
        onPrimary: FlightyColors.canvas,
      ),
      cardTheme: CardThemeData(
        color: FlightyColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: FlightyColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: FlightyColors.surfaceElevated,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: FlightyColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: FlightyColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: FlightyColors.accent, width: 1.5),
        ),
        labelStyle: const TextStyle(color: FlightyColors.textSecondary),
        hintStyle: const TextStyle(color: FlightyColors.textMuted),
      ),
      dividerColor: FlightyColors.borderSubtle,
    );
  }
}
