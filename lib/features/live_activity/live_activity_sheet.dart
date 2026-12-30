import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/l10n/locale_controller.dart';
import '../../app/theme/flighty_theme.dart';
import '../flights/state/flights_controller.dart';
import '../flights/widgets/status_pill.dart';
import 'live_flight_activity_controller.dart';
import 'live_flight_activity_payload.dart';

/// Bottom sheet for pinning/unpinning the active flight to:
/// - **iOS (M10):** Lock Screen Live Activity & Dynamic Island (ActivityKit)
/// - **Android (M11):** Foreground Service ongoing telemetry notification
/// - **Web / Desktop:** Live lock-screen telemetry card preview
class LiveActivitySheet extends ConsumerWidget {
  const LiveActivitySheet({super.key});

  String _platformLabel(BuildContext context, bool isSupported) {
    final l10n = context.l10n;
    if (kIsWeb) return l10n.liveActivityPlatformWeb;
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        return l10n.liveActivityPlatformIos;
      case TargetPlatform.android:
        return l10n.liveActivityPlatformAndroid;
      default:
        return isSupported
            ? l10n.liveActivityPlatformMobile
            : l10n.liveActivityPlatformWeb;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final live = ref.watch(liveActivityControllerProvider);
    final selectedCard = ref.watch(selectedFlightCardStateProvider);

    final previewPayload = live.activePayload ??
        (selectedCard == null
            ? null
            : LiveFlightActivityPayload.fromCardState(selectedCard));

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: FlightyColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.notifications_active_rounded,
                    color: FlightyColors.green,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.liveActivityTitle,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: FlightyColors.textPrimary,
                          ),
                        ),
                        Text(
                          _platformLabel(context, live.isSupported),
                          style: const TextStyle(
                            fontSize: 12,
                            color: FlightyColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: live.isActive
                          ? FlightyColors.greenContainer
                          : FlightyColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: live.isActive
                            ? FlightyColors.green.withValues(alpha: 0.45)
                            : FlightyColors.border,
                      ),
                    ),
                    child: Text(
                      live.isActive
                          ? l10n.liveActivityBadgeLive
                          : l10n.liveActivityBadgeOff,
                      style: FlightyTextStyles.monoPill.copyWith(
                        fontSize: 11,
                        color: live.isActive
                            ? FlightyColors.green
                            : FlightyColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Opt-in toggle
              Material(
                color: FlightyColors.surfaceElevated,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: FlightyColors.border),
                ),
                child: SwitchListTile(
                  value: live.isEnabled,
                  activeThumbColor: FlightyColors.green,
                  onChanged: (bool value) => ref
                      .read(liveActivityControllerProvider.notifier)
                      .setEnabled(value),
                  title: Text(
                    l10n.liveActivityEnableTitle,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: FlightyColors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    l10n.liveActivityEnableSubtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: FlightyColors.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Lock-screen / Dynamic Island / Ongoing Notification preview card
              Text(
                l10n.liveActivityPreviewHeader.toUpperCase(),
                style: FlightyTextStyles.monoCaption,
              ),
              const SizedBox(height: 8),
              if (previewPayload == null)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: FlightyColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: FlightyColors.border),
                  ),
                  child: Text(
                    l10n.liveActivityNoFlightSelected,
                    style: const TextStyle(
                      fontSize: 13,
                      color: FlightyColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                )
              else
                _LockScreenTelemetryPreview(payload: previewPayload),

              const SizedBox(height: 14),

              if (selectedCard != null)
                Row(
                  children: <Widget>[
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          await ref
                              .read(liveActivityControllerProvider.notifier)
                              .startTrackingCard(selectedCard);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context)
                            ..clearSnackBars()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(
                                  l10n.liveActivityPinnedSnack(
                                    selectedCard.flight.routeLabel,
                                  ),
                                ),
                              ),
                            );
                        },
                        icon: const Icon(Icons.push_pin_rounded, size: 18),
                        label: Text(l10n.liveActivityPinSelected),
                        style: FilledButton.styleFrom(
                          backgroundColor: FlightyColors.green,
                          foregroundColor: FlightyColors.canvas,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          textStyle:
                              const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    if (live.isActive) ...<Widget>[
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: () async {
                          await ref
                              .read(liveActivityControllerProvider.notifier)
                              .stopTracking();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context)
                            ..clearSnackBars()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(l10n.liveActivityStoppedSnack),
                              ),
                            );
                        },
                        icon: const Icon(Icons.stop_circle_outlined, size: 18),
                        label: Text(l10n.liveActivityStop),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: FlightyColors.red,
                          side: BorderSide(
                            color: FlightyColors.red.withValues(alpha: 0.5),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LockScreenTelemetryPreview extends StatelessWidget {
  const _LockScreenTelemetryPreview({required this.payload});

  final LiveFlightActivityPayload payload;

  @override
  Widget build(BuildContext context) {
    final accent = FlightyColors.foregroundFor(payload.severity);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0A0F18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.flight_takeoff_rounded, size: 16, color: accent),
              const SizedBox(width: 6),
              Text(
                payload.designator,
                style: FlightyTextStyles.monoPill.copyWith(
                  color: FlightyColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              StatusPill(
                label: payload.pillLabel,
                severity: payload.severity,
                isLive: true,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Text(
                payload.originIata,
                style: FlightyTextStyles.iataCodeCompact.copyWith(fontSize: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: payload.progressFraction.clamp(0.04, 1.0),
                    minHeight: 5,
                    backgroundColor: FlightyColors.border,
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                payload.destinationIata,
                style: FlightyTextStyles.iataCodeCompact.copyWith(fontSize: 22),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: _PreviewMetric(
                  label: payload.primaryLabel,
                  value: payload.primaryValue,
                ),
              ),
              Expanded(
                child: _PreviewMetric(
                  label: payload.secondaryLabel,
                  value: payload.secondaryValue,
                ),
              ),
              Expanded(
                child: _PreviewMetric(
                  label: payload.tertiaryLabel,
                  value: payload.tertiaryValue,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PreviewMetric extends StatelessWidget {
  const _PreviewMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label.toUpperCase(),
          style: FlightyTextStyles.monoCaption.copyWith(fontSize: 9.5),
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: FlightyTextStyles.monoTelemetry.copyWith(fontSize: 12.5),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
