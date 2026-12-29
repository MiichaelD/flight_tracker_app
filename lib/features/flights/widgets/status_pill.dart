import 'package:flutter/material.dart';

import '../../../app/theme/flighty_theme.dart';
import '../../../domain/models/operational_status.dart';

/// Semantic "Pack, Wrap & Color" status badge (Green / Amber / Red).
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.severity,
    this.isLive = false,
    this.compact = false,
  });

  final String label;
  final StatusSeverity severity;
  final bool isLive;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final fg = FlightyColors.foregroundFor(severity);
    final bg = FlightyColors.containerFor(severity);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 11,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (isLive) ...<Widget>[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: fg,
                shape: BoxShape.circle,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: fg.withValues(alpha: 0.7),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: FlightyTextStyles.monoPill.copyWith(
              color: fg,
              fontSize: compact ? 11 : 12,
            ),
          ),
        ],
      ),
    );
  }
}
