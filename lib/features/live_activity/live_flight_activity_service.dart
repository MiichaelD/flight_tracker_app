import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'live_flight_activity_payload.dart';

/// Platform bridge for iOS ActivityKit Live Activities (M10) and Android
/// Foreground Service ongoing notifications (M11).
abstract class LiveFlightActivityBridge {
  Future<bool> isSupported();
  Future<bool> requestPermission();
  Future<bool> startOrUpdate(LiveFlightActivityPayload payload);
  Future<void> stop();
}

/// Default [MethodChannel]-backed implementation communicating with:
/// - `MainActivity.kt` / `FlightLiveNotificationService.kt` on Android
/// - `AppDelegate.swift` / `LiveActivityManager.swift` on iOS
///
/// Safely degrades to no-op on Web and Desktop without throwing.
class MethodChannelLiveFlightActivityBridge
    implements LiveFlightActivityBridge {
  MethodChannelLiveFlightActivityBridge([MethodChannel? channel])
      : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'com.example.flight_tracker/live_activity';

  final MethodChannel _channel;

  bool get _isMobilePlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  @override
  Future<bool> isSupported() async {
    if (!_isMobilePlatform) return false;
    try {
      final result = await _channel.invokeMethod<bool>('isSupported');
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (!_isMobilePlatform) return false;
    try {
      final result = await _channel.invokeMethod<bool>('requestPermission');
      return result ?? true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> startOrUpdate(LiveFlightActivityPayload payload) async {
    if (!_isMobilePlatform) return false;
    try {
      final result = await _channel.invokeMethod<bool>(
        'startOrUpdate',
        payload.toChannelMap(),
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> stop() async {
    if (!_isMobilePlatform) return;
    try {
      await _channel.invokeMethod<void>('stop');
    } on MissingPluginException {
      // No-op when native channel is absent (e.g. headless widget tests).
    } on PlatformException {
      // Ignore stop errors if service was already dismissed.
    }
  }
}
