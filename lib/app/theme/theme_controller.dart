import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/flight_local_repository.dart';
import '../../data/local/local_database_providers.dart';

/// User-selectable app theme preference (persisted in Drift `sync_metadata`).
enum AppThemePreference {
  system(code: null, themeMode: ThemeMode.system),
  light(code: 'light', themeMode: ThemeMode.light),
  dark(code: 'dark', themeMode: ThemeMode.dark);

  const AppThemePreference({required this.code, required this.themeMode});

  final String? code;
  final ThemeMode themeMode;

  static AppThemePreference fromCode(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized == 'light') return AppThemePreference.light;
    if (normalized == 'dark') return AppThemePreference.dark;
    return AppThemePreference.system;
  }
}

/// Manages and persists the user's preferred theme mode (`system`, `light`, or
/// `dark`) inside Drift's `sync_metadata` table (`ui_theme_mode`).
class ThemeController extends Notifier<AppThemePreference> {
  Completer<void> _hydrationCompleter = Completer<void>();
  bool _disposed = false;
  bool _userChanged = false;

  Future<void> get whenHydrated => _hydrationCompleter.future;

  @override
  AppThemePreference build() {
    _disposed = false;
    _userChanged = false;
    _hydrationCompleter = Completer<void>();
    ref.onDispose(() {
      _disposed = true;
    });
    unawaited(_hydrate());
    return AppThemePreference.system;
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
      final saved = await repo.getAppThemeMode();
      if (_disposed || _userChanged) return;
      state = AppThemePreference.fromCode(saved);
    } catch (e) {
      debugPrint('Theme hydration skipped: $e');
    } finally {
      if (!_hydrationCompleter.isCompleted) {
        _hydrationCompleter.complete();
      }
    }
  }

  Future<void> setTheme(AppThemePreference preference) async {
    _userChanged = true;
    state = preference;
    final repo = _tryReadRepo();
    if (repo == null) return;
    try {
      await repo.setAppThemeMode(preference.code);
    } catch (e) {
      debugPrint('Theme persistence skipped: $e');
    }
  }
}

final themeControllerProvider =
    NotifierProvider<ThemeController, AppThemePreference>(ThemeController.new);
