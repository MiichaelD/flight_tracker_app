import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/flight_local_repository.dart';
import '../../data/local/local_database_providers.dart';
import '../../domain/models/operational_status.dart';
import '../../l10n/app_localizations.dart';

/// Supported user-selectable app languages.
///
/// Adding another language later only requires creating `lib/l10n/app_<code>.arb`,
/// running `flutter gen-l10n`, and adding an entry here.
enum AppLanguage {
  system(code: null, nativeName: 'System'),
  en(code: 'en', nativeName: 'English'),
  es(code: 'es', nativeName: 'Español');

  const AppLanguage({required this.code, required this.nativeName});

  final String? code;
  final String nativeName;

  Locale? get locale => code == null ? null : Locale(code!);

  static AppLanguage fromCode(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized == null || normalized.isEmpty) {
      return AppLanguage.system;
    }
    for (final lang in AppLanguage.values) {
      if (lang.code == normalized) return lang;
    }
    return AppLanguage.system;
  }
}

/// Manages and persists the user's preferred app language inside Drift's
/// `sync_metadata` table (`ui_locale`). Defaults to [AppLanguage.system].
class LocaleController extends Notifier<AppLanguage> {
  Completer<void> _hydrationCompleter = Completer<void>();
  bool _disposed = false;
  bool _userChanged = false;

  Future<void> get whenHydrated => _hydrationCompleter.future;

  @override
  AppLanguage build() {
    _disposed = false;
    _userChanged = false;
    _hydrationCompleter = Completer<void>();
    ref.onDispose(() {
      _disposed = true;
    });
    unawaited(_hydrate());
    return AppLanguage.system;
  }

  FlightLocalRepository? _tryReadRepo() {
    try {
      return ref.read(flightLocalRepositoryProvider);
    } catch (_) {
      return null;
    }
  }

  Future<void> _hydrate() async {
    try {
      final repo = _tryReadRepo();
      if (repo == null) return;
      final savedCode = await repo.getAppLocaleCode();
      if (_disposed || _userChanged) return;
      state = AppLanguage.fromCode(savedCode);
    } catch (e) {
      debugPrint('Locale hydration skipped: $e');
    } finally {
      if (!_hydrationCompleter.isCompleted) {
        _hydrationCompleter.complete();
      }
    }
  }

  Future<void> setLanguage(AppLanguage language) async {
    _userChanged = true;
    state = language;
    final repo = _tryReadRepo();
    if (repo == null) return;
    try {
      await repo.setAppLocaleCode(language.code);
    } catch (e) {
      debugPrint('Locale persistence skipped: $e');
    }
  }
}

final localeControllerProvider =
    NotifierProvider<LocaleController, AppLanguage>(LocaleController.new);

/// Convenience accessor for generated [AppLocalizations].
extension AppLocalizationsContextX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}

/// Maps each of the 15 [FlightPhase] values to its localized display label.
String localizedPhaseName(AppLocalizations l10n, FlightPhase phase) {
  switch (phase) {
    case FlightPhase.farOut:
      return l10n.phaseFarOut;
    case FlightPhase.checkInWindow:
      return l10n.phaseCheckInOpen;
    case FlightPhase.headToAirport:
      return l10n.phaseHeadToAirport;
    case FlightPhase.inboundAircraftTracking:
      return l10n.phaseInboundTracking;
    case FlightPhase.atGate:
      return l10n.phaseAtGate;
    case FlightPhase.boardingActive:
      return l10n.phaseBoardingActive;
    case FlightPhase.taxiingAndDeparture:
      return l10n.phaseTaxiingDeparture;
    case FlightPhase.airborneClimb:
      return l10n.phaseAirborneClimb;
    case FlightPhase.inFlightCruising:
      return l10n.phaseInFlightCruising;
    case FlightPhase.descentAndApproach:
      return l10n.phaseDescentApproach;
    case FlightPhase.landedAndTaxiToGate:
      return l10n.phaseLandedTaxiToGate;
    case FlightPhase.connectionAssistant:
      return l10n.phaseConnectionAssistant;
    case FlightPhase.baggageClaim:
      return l10n.phaseBaggageClaim;
    case FlightPhase.tripCompleted:
      return l10n.phaseTripCompleted;
    case FlightPhase.delayOrCancellation:
      return l10n.phaseDisrupted;
  }
}
