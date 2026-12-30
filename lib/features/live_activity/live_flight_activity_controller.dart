import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/flight_local_repository.dart';
import '../../data/local/local_database_providers.dart';
import '../flights/engine/smart_state_engine.dart';
import '../flights/state/flights_controller.dart';
import 'live_flight_activity_payload.dart';
import 'live_flight_activity_service.dart';

/// Reactive state for native iOS Live Activities (M10) and Android Ongoing
/// Telemetry Notifications (M11).
class LiveActivityState {
  const LiveActivityState({
    this.isEnabled = false,
    this.isSupported = false,
    this.isActive = false,
    this.activeFlightId,
    this.activePayload,
    this.lastUpdatedAtUtc,
    this.isHydrated = false,
  });

  final bool isEnabled;
  final bool isSupported;
  final bool isActive;
  final String? activeFlightId;
  final LiveFlightActivityPayload? activePayload;
  final DateTime? lastUpdatedAtUtc;
  final bool isHydrated;

  LiveActivityState copyWith({
    bool? isEnabled,
    bool? isSupported,
    bool? isActive,
    String? activeFlightId,
    LiveFlightActivityPayload? activePayload,
    DateTime? lastUpdatedAtUtc,
    bool? isHydrated,
    bool clearActive = false,
  }) {
    return LiveActivityState(
      isEnabled: isEnabled ?? this.isEnabled,
      isSupported: isSupported ?? this.isSupported,
      isActive: clearActive ? false : (isActive ?? this.isActive),
      activeFlightId:
          clearActive ? null : (activeFlightId ?? this.activeFlightId),
      activePayload:
          clearActive ? null : (activePayload ?? this.activePayload),
      lastUpdatedAtUtc: lastUpdatedAtUtc ?? this.lastUpdatedAtUtc,
      isHydrated: isHydrated ?? this.isHydrated,
    );
  }
}

final liveFlightActivityBridgeProvider =
    Provider<LiveFlightActivityBridge>((ref) {
  return MethodChannelLiveFlightActivityBridge();
});

/// Opt-in controller keeping the active iOS Live Activity / Android Ongoing
/// Notification synchronized with the selected flight's 15-state telemetry.
class LiveActivityController extends Notifier<LiveActivityState> {
  Completer<void> _hydrationCompleter = Completer<void>();
  bool _disposed = false;

  Future<void> get whenHydrated => _hydrationCompleter.future;

  @override
  LiveActivityState build() {
    _disposed = false;
    _hydrationCompleter = Completer<void>();

    ref.onDispose(() {
      _disposed = true;
    });

    // Listen to live 15-state telemetry updates and push to native when pinned.
    ref.listen<FlightCardState?>(
      selectedFlightCardStateProvider,
      (FlightCardState? previous, FlightCardState? next) {
        if (_disposed || !state.isEnabled || !state.isActive) return;
        if (next == null) {
          unawaited(stopTracking());
          return;
        }
        if (state.activeFlightId == null ||
            state.activeFlightId == next.flight.id) {
          unawaited(_pushCardUpdate(next));
        }
      },
    );

    unawaited(_hydrate());
    return const LiveActivityState();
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
      final bridge = ref.read(liveFlightActivityBridgeProvider);
      final supported = await bridge.isSupported();
      final repo = _tryReadRepo();
      final enabled = repo == null ? false : await repo.getLiveActivityEnabled();
      if (_disposed) return;

      state = state.copyWith(
        isSupported: supported,
        isEnabled: enabled,
        isHydrated: true,
      );
    } catch (e) {
      debugPrint('LiveActivity hydration skipped: $e');
      if (!_disposed) {
        state = state.copyWith(isHydrated: true);
      }
    } finally {
      if (!_hydrationCompleter.isCompleted) {
        _hydrationCompleter.complete();
      }
    }
  }

  /// Toggles the persisted opt-in preference for Live Activities / Ongoing
  /// Notifications. Turning off immediately dismisses any active surface.
  Future<void> setEnabled(bool enabled) async {
    final repo = _tryReadRepo();
    if (repo != null) {
      try {
        await repo.setLiveActivityEnabled(enabled);
      } catch (e) {
        debugPrint('LiveActivity preference write skipped: $e');
      }
    }

    if (!enabled) {
      await ref.read(liveFlightActivityBridgeProvider).stop();
      if (!_disposed) {
        state = state.copyWith(isEnabled: false, clearActive: true);
      }
      return;
    }

    final bridge = ref.read(liveFlightActivityBridgeProvider);
    if (state.isSupported) {
      await bridge.requestPermission();
    }
    if (!_disposed) {
      state = state.copyWith(isEnabled: true);
    }

    final selected = ref.read(selectedFlightCardStateProvider);
    if (selected != null) {
      await startTrackingCard(selected);
    }
  }

  /// Pins [card] to the iOS Live Activity / Dynamic Island or Android Ongoing
  /// Notification (or updates the live preview state on unsupported hosts).
  Future<bool> startTrackingCard(FlightCardState card) async {
    if (!state.isEnabled) {
      final repo = _tryReadRepo();
      if (repo != null) {
        try {
          await repo.setLiveActivityEnabled(true);
        } catch (_) {}
      }
      if (!_disposed) {
        state = state.copyWith(isEnabled: true);
      }
    }

    final bridge = ref.read(liveFlightActivityBridgeProvider);
    if (state.isSupported) {
      await bridge.requestPermission();
    }
    return _pushCardUpdate(card);
  }

  Future<bool> _pushCardUpdate(FlightCardState card) async {
    final now = DateTime.now().toUtc();
    final payload = LiveFlightActivityPayload.fromCardState(card, nowUtc: now);
    final bridge = ref.read(liveFlightActivityBridgeProvider);

    var pushedNatively = false;
    if (state.isSupported) {
      pushedNatively = await bridge.startOrUpdate(payload);
    }

    if (!_disposed) {
      state = state.copyWith(
        isActive: true,
        activeFlightId: card.flight.id,
        activePayload: payload,
        lastUpdatedAtUtc: now,
      );
    }
    return pushedNatively;
  }

  /// Stops and dismisses any active Live Activity or Android Ongoing
  /// Notification while keeping the user's preference intact.
  Future<void> stopTracking() async {
    await ref.read(liveFlightActivityBridgeProvider).stop();
    if (!_disposed) {
      state = state.copyWith(clearActive: true);
    }
  }
}

final liveActivityControllerProvider =
    NotifierProvider<LiveActivityController, LiveActivityState>(
  LiveActivityController.new,
);
