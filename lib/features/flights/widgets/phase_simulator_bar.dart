import 'package:flutter/material.dart';

import '../../../app/l10n/locale_controller.dart';
import '../../../app/theme/flighty_theme.dart';
import '../../../domain/models/operational_status.dart';

/// Horizontal 15-state smart phase switcher ("Auto" + Phases 1–15) allowing
/// live testing of every FlightCard and map mutation.
class PhaseSimulatorBar extends StatelessWidget {
  const PhaseSimulatorBar({
    super.key,
    required this.selectedPhase,
    required this.onPhaseSelected,
  });

  final FlightPhase? selectedPhase;
  final ValueChanged<FlightPhase?> onPhaseSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              l10n.simulatorTitle,
              style: FlightyTextStyles.monoCaption,
            ),
            const Spacer(),
            Text(
              selectedPhase == null
                  ? l10n.simulatorLiveAuto
                  : l10n.simulatorSimulating,
              style: FlightyTextStyles.monoCaption.copyWith(
                color: selectedPhase == null
                    ? FlightyColors.green
                    : FlightyColors.amber,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 34,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: <Widget>[
              _PhaseChip(
                label: l10n.simulatorAuto,
                selected: selectedPhase == null,
                accentColor: FlightyColors.accent,
                onTap: () => onPhaseSelected(null),
              ),
              const SizedBox(width: 6),
              for (final phase in FlightPhase.values) ...<Widget>[
                _PhaseChip(
                  label:
                      '${phase.phaseNumber}. ${localizedPhaseName(l10n, phase)}',
                  selected: selectedPhase == phase,
                  accentColor:
                      FlightyColors.foregroundFor(phase.defaultSeverity),
                  onTap: () => onPhaseSelected(phase),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PhaseChip extends StatelessWidget {
  const _PhaseChip({
    required this.label,
    required this.selected,
    required this.accentColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? accentColor.withValues(alpha: 0.2)
              : FlightyColors.surfaceElevated,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? accentColor : FlightyColors.border,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: FlightyTextStyles.monoPill.copyWith(
              fontSize: 11,
              color: selected ? accentColor : FlightyColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
