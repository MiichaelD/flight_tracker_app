import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../app/l10n/locale_controller.dart';
import '../../../app/theme/flighty_theme.dart';
import '../../../domain/models/models.dart';
import '../engine/smart_state_engine.dart';
import 'status_pill.dart';

/// High-contrast Airport Departure Board flight card that mutates dynamically
/// across all 15 context-aware smart states.
class FlightCard extends StatelessWidget {
  const FlightCard({
    super.key,
    required this.cardState,
    this.onActionTap,
    this.onEditTap,
    this.onOpenWalletTap,
  });

  final FlightCardState cardState;
  final VoidCallback? onActionTap;
  final VoidCallback? onEditTap;
  final VoidCallback? onOpenWalletTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final flight = cardState.flight;
    final accentColor = FlightyColors.foregroundFor(cardState.severity);
    final depDateLabel = DateFormat('MMM yyyy', l10n.localeName).format(
      flight.schedule.scheduledDeparture.toUtc(),
    );
    final depTimeLabel = DateFormat('HH:mm').format(
      flight.schedule.effectiveDeparture.toUtc(),
    );
    final arrTimeLabel = DateFormat('HH:mm').format(
      flight.schedule.effectiveArrival.toUtc(),
    );
    final isLogbookEntry = flight.airlineCode == 'LOG';

    final headerSubtitle = <String>[
      if (!isLogbookEntry) flight.designator else depDateLabel.toUpperCase(),
      if (flight.aircraft != null) flight.aircraft!.model.toUpperCase(),
      if (isLogbookEntry) '${cardState.totalDistanceMiles.round()} MI',
    ].join(' · ');

    return Container(
      decoration: BoxDecoration(
        color: FlightyColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: FlightyColors.border),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Row 1: Flight designator + Status Pill
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  headerSubtitle,
                  style: FlightyTextStyles.monoCaption.copyWith(
                    color: FlightyColors.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(
                label: cardState.pillLabel,
                severity: cardState.severity,
                isLive: cardState.isLivePulse,
              ),
              if (onEditTap != null) ...<Widget>[
                const SizedBox(width: 4),
                IconButton(
                  tooltip: l10n.tooltipFlightDetailsEdit,
                  onPressed: onEditTap,
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 30,
                    minHeight: 30,
                  ),
                  icon: Icon(
                    Icons.edit_note_rounded,
                    size: 20,
                    color: FlightyColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 18),

          // Row 2: Airport Departure Board IATA Route Display
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      flight.origin.iataCode,
                      style: FlightyTextStyles.iataCode,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      flight.origin.city,
                      style: TextStyle(
                        fontSize: 13,
                        color: FlightyColors.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (!isLogbookEntry) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        '${depTimeLabel}Z',
                        style: FlightyTextStyles.monoCaption,
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Column(
                  children: <Widget>[
                    Icon(
                      Icons.flight_takeoff_rounded,
                      size: 20,
                      color: accentColor,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatDuration(flight.schedule.effectiveDuration),
                      style: FlightyTextStyles.monoCaption,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      flight.destination.iataCode,
                      style: FlightyTextStyles.iataCode,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      flight.destination.city,
                      style: TextStyle(
                        fontSize: 13,
                        color: FlightyColors.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                    ),
                    if (!isLogbookEntry) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        '${arrTimeLabel}Z',
                        style: FlightyTextStyles.monoCaption,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Row 3: Great-circle progress track
          _GreatCircleProgressBar(
            progress: cardState.progressFraction,
            accentColor: accentColor,
            isDeadReckoning: cardState.telemetry?.isDeadReckoning ?? false,
            isAirborne: cardState.phase.category == PhaseCategory.airborne,
          ),

          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 14),

          // Row 4: 3-column tabular telemetry strip
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: _TelemetryCell(
                  data: cardState.primaryCell,
                  accentColor: accentColor,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TelemetryCell(
                  data: cardState.secondaryCell,
                  accentColor: accentColor,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TelemetryCell(
                  data: cardState.tertiaryCell,
                  accentColor: accentColor,
                ),
              ),
            ],
          ),

          // Optional passenger note (e.g. imported "Not taken" or personal memo)
          if (flight.passenger?.notes != null &&
              flight.passenger!.notes!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: FlightyColors.surfaceElevated,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: FlightyColors.borderSubtle),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.sticky_note_2_outlined,
                    size: 14,
                    color: FlightyColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      flight.passenger!.notes!,
                      style: TextStyle(
                        fontSize: 12,
                        color: FlightyColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Row 5: Smart State phase footer + context CTA
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: FlightyColors.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: FlightyColors.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'PHASE ${cardState.phase.phaseNumber.toString().padLeft(2, '0')}/15 · ${cardState.phase.category.label}',
                        style: FlightyTextStyles.monoCaption.copyWith(
                          color: FlightyColors.accent,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        cardState.phase.displayName,
                        style: FlightyTextStyles.monoCaption.copyWith(
                          color: FlightyColors.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  cardState.adaptationSummary,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: FlightyColors.textSecondary,
                  ),
                ),
                if ((cardState.actionLabel != null && onActionTap != null) ||
                    onOpenWalletTap != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      if (cardState.actionLabel != null && onActionTap != null)
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: onActionTap,
                            style: FilledButton.styleFrom(
                              backgroundColor:
                                  accentColor.withValues(alpha: 0.16),
                              foregroundColor: accentColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(Icons.bolt_rounded, size: 16),
                            label: Text(
                              cardState.actionLabel!,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      if (cardState.actionLabel != null &&
                          onActionTap != null &&
                          onOpenWalletTap != null)
                        const SizedBox(width: 8),
                      if (onOpenWalletTap != null)
                        OutlinedButton.icon(
                          key: const ValueKey<String>('flight_card_wallet_btn'),
                          onPressed: onOpenWalletTap,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: FlightyColors.textPrimary,
                            side: BorderSide(color: FlightyColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                          icon: Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 16,
                            color: FlightyColors.amber,
                          ),
                          label: Text(
                            l10n.actionOpenWallet,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final totalMins = duration.inMinutes.abs();
    final hours = totalMins ~/ 60;
    final mins = totalMins % 60;
    if (hours == 0) return '${mins}m';
    return '${hours}h ${mins.toString().padLeft(2, '0')}m';
  }
}

class _TelemetryCell extends StatelessWidget {
  const _TelemetryCell({
    required this.data,
    required this.accentColor,
  });

  final TelemetryCellData data;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          data.label,
          style: FlightyTextStyles.monoCaption,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Text(
          data.value,
          style: FlightyTextStyles.monoTelemetry.copyWith(
            color: data.highlight ? accentColor : FlightyColors.textPrimary,
            fontSize: 14,
          ),
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
        ),
      ],
    );
  }
}

class _GreatCircleProgressBar extends StatelessWidget {
  const _GreatCircleProgressBar({
    required this.progress,
    required this.accentColor,
    required this.isDeadReckoning,
    required this.isAirborne,
  });

  final double progress;
  final Color accentColor;
  final bool isDeadReckoning;
  final bool isAirborne;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final width = constraints.maxWidth;
            final planeLeft = (width - 18) * clamped;
            return SizedBox(
              height: 20,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: <Widget>[
                  Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: FlightyColors.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  FractionallySizedBox(
                    widthFactor: clamped,
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: accentColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Positioned(
                    left: planeLeft,
                    child: Icon(
                      Icons.airplanemode_active_rounded,
                      size: 18,
                      color: FlightyColors.textPrimary,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        if (isAirborne) ...<Widget>[
          const SizedBox(height: 4),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${(clamped * 100).round()}% COMPLETE',
                  style: FlightyTextStyles.monoCaption,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isDeadReckoning) ...<Widget>[
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'OFFLINE DEAD-RECKONING',
                    style: FlightyTextStyles.monoCaption.copyWith(
                      color: FlightyColors.green,
                    ),
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}
