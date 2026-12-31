import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/l10n/locale_controller.dart';
import '../../app/theme/flighty_theme.dart';
import '../../core/utils/clipboard_helper.dart';
import '../../core/utils/country_flag.dart';
import '../../core/utils/image_exporter.dart';
import '../flights/state/flights_controller.dart';
import 'passport_stats_engine.dart';

/// Captures a [RepaintBoundary] widget referenced by [boundaryKey] into raw
/// PNG bytes using Flutter's built-in `RenderRepaintBoundary.toImage()`.
Future<Uint8List?> captureRepaintBoundaryToPng(
  GlobalKey boundaryKey, {
  double pixelRatio = 3.0,
}) async {
  final renderObject = boundaryKey.currentContext?.findRenderObject();
  if (renderObject is! RenderRepaintBoundary) return null;
  final image = await renderObject.toImage(pixelRatio: pixelRatio);
  try {
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

/// Embossed Year-in-Review Passport modal sheet with year selector and 1-tap
/// PNG image export/share via Flutter's built-in `RepaintBoundary.toImage()`
/// (M17 — zero new pub packages).
class YearInReviewSheet extends ConsumerStatefulWidget {
  const YearInReviewSheet({
    super.key,
    this.initialYear,
    this.onExportPngBytes,
  });

  /// Calendar year to highlight initially (`null` selects the most recent year
  /// with flights, or All Time if no years exist).
  final int? initialYear;

  /// Optional test hook overriding [ImageExporter.exportPngBytes].
  final Future<ImageExportResult> Function(
    Uint8List bytes, {
    required String filename,
  })? onExportPngBytes;

  @override
  ConsumerState<YearInReviewSheet> createState() => _YearInReviewSheetState();
}

class _YearInReviewSheetState extends ConsumerState<YearInReviewSheet> {
  final GlobalKey _passportBoundaryKey = GlobalKey();
  int? _selectedYear; // null == All Time
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    final years = ref.read(flightsControllerProvider).availableYears;
    if (widget.initialYear != null) {
      _selectedYear = widget.initialYear;
    } else if (years.isNotEmpty) {
      _selectedYear = years.first;
    }
  }

  String _formatInt(int value) {
    final raw = value.toString();
    final buf = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      final rem = raw.length - i;
      if (i > 0 && rem % 3 == 0) buf.write(',');
      buf.write(raw[i]);
    }
    return buf.toString();
  }

  String _formatHours(Duration duration) {
    final hours = duration.inHours;
    final mins = duration.inMinutes % 60;
    if (hours == 0) return '${mins}m';
    return '${_formatInt(hours)}h ${mins}m';
  }

  Future<void> _exportPassportPng() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);

    final l10n = context.l10n;
    final slug = _selectedYear != null ? '${_selectedYear!}' : 'all_time';
    final filename = 'flight_passport_$slug.png';

    try {
      final pngBytes = await captureRepaintBoundaryToPng(
        _passportBoundaryKey,
        pixelRatio: 3.0,
      );
      if (pngBytes == null || pngBytes.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(l10n.yearInReviewExportFailed)));
        return;
      }

      final exporter = widget.onExportPngBytes ?? ImageExporter.exportPngBytes;
      final result = await exporter(pngBytes, filename: filename);
      if (!mounted) return;

      final String message;
      if (result.success) {
        message = result.isWebDownload
            ? l10n.yearInReviewExportedWeb(
                result.savedPathOrFilename ?? filename,
              )
            : l10n.yearInReviewExportedFile(
                result.savedPathOrFilename ?? filename,
              );
      } else {
        message = l10n.yearInReviewExportFailed;
      }

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(message),
          ),
        );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _copyTextSummary(PassportStats stats, String title) async {
    final l10n = context.l10n;
    final lines = <String>[
      '✈️ $title',
      '• ${l10n.passportFlights}: ${stats.totalFlights}',
      '• ${l10n.passportDistance}: ${_formatInt(stats.totalMiles.round())} mi (${_formatInt(stats.totalKilometers.round())} km)',
      '• ${l10n.passportFlightTime}: ${_formatHours(stats.totalDuration)}',
      '• ${l10n.passportAirports}: ${stats.uniqueAirportCount} · ${l10n.passportCountries}: ${stats.uniqueCountryCount}',
      '• ${l10n.passportEarthLaps}: ${stats.earthCircumnavigations.toStringAsFixed(2)}× · ${l10n.passportToMoon}: ${stats.moonProgressPercent.toStringAsFixed(1)}%',
      if (stats.topRoute != null)
        '• ${l10n.passportTopRoute}: ${stats.topRoute!.label} (${stats.topRoute!.flightCount}×)',
      if (stats.longestFlight != null)
        '• ${l10n.passportLongestFlight}: ${stats.longestFlight!.routeLabel}',
    ];
    final ok = await ClipboardHelper.copyText(lines.join('\n'));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(ok ? l10n.passportCopiedSnack : l10n.snackCopyFailed),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dashboard = ref.watch(flightsControllerProvider);
    final years = dashboard.availableYears;

    final scopedFlights = _selectedYear == null
        ? dashboard.flights.where((f) => !f.isDeleted).toList(growable: false)
        : dashboard.flights
            .where(
              (f) =>
                  !f.isDeleted &&
                  f.schedule.scheduledDeparture.toUtc().year == _selectedYear,
            )
            .toList(growable: false);
    final stats = const PassportStatsEngine().compute(scopedFlights);
    final title = _selectedYear != null
        ? l10n.yearInReviewTitle(_selectedYear!)
        : l10n.yearInReviewAllTimeTitle;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.92,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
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

              // Sheet Header
              Row(
                children: <Widget>[
                  Icon(
                    Icons.auto_awesome_rounded,
                    color: FlightyColors.amber,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: FlightyColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.actionDone,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),

              // Year Selector Chips
              if (years.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                SizedBox(
                  height: 34,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        for (final yr in years) ...<Widget>[
                          _YearChoicePill(
                            label: '$yr',
                            selected: _selectedYear == yr,
                            onTap: () => setState(() => _selectedYear = yr),
                          ),
                          const SizedBox(width: 6),
                        ],
                        _YearChoicePill(
                          label: l10n.dateSliceAllTime,
                          selected: _selectedYear == null,
                          onTap: () => setState(() => _selectedYear = null),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),

              // Scrollable Embossed Passport Card inside RepaintBoundary
              Flexible(
                child: SingleChildScrollView(
                  child: RepaintBoundary(
                    key: _passportBoundaryKey,
                    child: _EmbossedPassportCard(
                      yearLabel: _selectedYear != null
                          ? '${_selectedYear!}'
                          : l10n.dateSliceAllTimeUpper,
                      stats: stats,
                      formatInt: _formatInt,
                      formatHours: _formatHours,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Action Row: 1-tap PNG Export + Copy Text
              Row(
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: stats.isEmpty
                        ? null
                        : () => _copyTextSummary(stats, title),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: FlightyColors.textPrimary,
                      side: BorderSide(color: FlightyColors.border),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    icon: const Icon(Icons.copy_rounded, size: 17),
                    label: Text(l10n.actionCopy),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      key: const ValueKey<String>('year_in_review_export_png_btn'),
                      onPressed: stats.isEmpty || _isExporting
                          ? null
                          : _exportPassportPng,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFE5B95C),
                        foregroundColor: const Color(0xFF0A1224),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      icon: _isExporting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF0A1224),
                              ),
                            )
                          : const Icon(Icons.ios_share_rounded, size: 18),
                      label: Text(
                        _isExporting
                            ? l10n.yearInReviewExporting
                            : l10n.yearInReviewExportPng,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmbossedPassportCard extends StatelessWidget {
  const _EmbossedPassportCard({
    required this.yearLabel,
    required this.stats,
    required this.formatInt,
    required this.formatHours,
  });

  final String yearLabel;
  final PassportStats stats;
  final String Function(int) formatInt;
  final String Function(Duration) formatHours;

  static const Color _gold = Color(0xFFE5B95C);
  static const Color _goldSoft = Color(0xFFBFA05A);
  static const Color _inkLight = Color(0xFFF6F8FC);
  static const Color _inkMuted = Color(0xFF9EB0CC);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final flags = stats.countries
        .map(countryFlagEmoji)
        .where((f) => f.isNotEmpty)
        .take(14)
        .toList(growable: false);

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Color(0xFF0B162C),
              Color(0xFF14274B),
              Color(0xFF0A1224),
            ],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: _gold.withValues(alpha: 0.65),
            width: 1.5,
          ),
        ),
        child: Stack(
          children: <Widget>[
            // Subtle embossed globe & compass lines
            Positioned.fill(
              child: CustomPaint(
                painter: _PassportWatermarkPainter(
                  strokeColor: _gold.withValues(alpha: 0.08),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // Embossed Header
                  Row(
                    children: <Widget>[
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _gold.withValues(alpha: 0.7),
                            width: 1.2,
                          ),
                          color: _gold.withValues(alpha: 0.12),
                        ),
                        child: const Icon(
                          Icons.public_rounded,
                          size: 18,
                          color: _gold,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.yearInReviewPassportEyebrow,
                              style: FlightyTextStyles.monoCaption.copyWith(
                                color: _gold,
                                fontSize: 9.5,
                                letterSpacing: 1.3,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.appTitle.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                                color: _inkLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _gold.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _gold.withValues(alpha: 0.65),
                          ),
                        ),
                        child: Text(
                          yearLabel,
                          style: FlightyTextStyles.monoPill.copyWith(
                            color: _gold,
                            fontSize: 13,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Big Hero Distance
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        formatInt(stats.totalMiles.round()),
                        style: const TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.4,
                          height: 1.0,
                          color: _inkLight,
                          fontFeatures: FlightyTextStyles.tabularFeatures,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Text(
                          'MI · ${formatInt(stats.totalKilometers.round())} KM',
                          style: FlightyTextStyles.monoCaption.copyWith(
                            color: _gold,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 4-column KPI strip
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _gold.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: _CardKpi(
                            label: l10n.passportFlights.toUpperCase(),
                            value: '${stats.totalFlights}',
                          ),
                        ),
                        Expanded(
                          child: _CardKpi(
                            label: l10n.passportAirports.toUpperCase(),
                            value: '${stats.uniqueAirportCount}',
                          ),
                        ),
                        Expanded(
                          child: _CardKpi(
                            label: l10n.passportCountries.toUpperCase(),
                            value: '${stats.uniqueCountryCount}',
                          ),
                        ),
                        Expanded(
                          child: _CardKpi(
                            label: l10n.passportFlightTime.toUpperCase(),
                            value: formatHours(stats.totalDuration),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Earth Laps & Moon Distance bar
                  Row(
                    children: <Widget>[
                      Text(
                        '${stats.earthCircumnavigations.toStringAsFixed(2)}× ${l10n.passportEarthLaps}',
                        style: FlightyTextStyles.monoCaption.copyWith(
                          color: _goldSoft,
                          fontSize: 10.5,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${l10n.passportToMoon} · ${stats.moonProgressPercent.toStringAsFixed(1)}%',
                        style: FlightyTextStyles.monoCaption.copyWith(
                          color: const Color(0xFF38BDF8),
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: (stats.moonProgressPercent / 100.0).clamp(0.0, 1.0),
                      minHeight: 5,
                      backgroundColor: Colors.white.withValues(alpha: 0.12),
                      valueColor: const AlwaysStoppedAnimation<Color>(_gold),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Highlights Grid
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      if (stats.longestFlight != null)
                        _EmbossedStatChip(
                          label: l10n.passportLongestFlight,
                          value:
                              '${stats.longestFlight!.routeLabel} (${formatInt((stats.longestFlight!.distanceMiles ?? 0).round())} mi)',
                        ),
                      if (stats.topRoute != null)
                        _EmbossedStatChip(
                          label: l10n.passportTopRoute,
                          value:
                              '${stats.topRoute!.label} (${stats.topRoute!.flightCount}×)',
                        ),
                      if (stats.topAirport != null)
                        _EmbossedStatChip(
                          label: l10n.passportTopAirport,
                          value:
                              '${stats.topAirport!.airport.iataCode} (${stats.topAirport!.visitCount}×)',
                        ),
                      if (stats.airlines.isNotEmpty)
                        _EmbossedStatChip(
                          label: l10n.yearInReviewTopAirline,
                          value: stats.airlines.first.label,
                        ),
                    ],
                  ),

                  // Country Flag Stamps Strip
                  if (flags.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 14),
                    Divider(
                      height: 1,
                      color: _gold.withValues(alpha: 0.25),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            flags.join('  '),
                            style: const TextStyle(fontSize: 18),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '✈ PASSPORT',
                          style: FlightyTextStyles.monoCaption.copyWith(
                            color: _inkMuted.withValues(alpha: 0.6),
                            fontSize: 9.5,
                            letterSpacing: 1.5,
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
      ),
    );
  }
}

class _CardKpi extends StatelessWidget {
  const _CardKpi({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: FlightyTextStyles.monoCaption.copyWith(
            color: const Color(0xFF9EB0CC),
            fontSize: 9,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: FlightyTextStyles.monoTelemetry.copyWith(
            color: const Color(0xFFF6F8FC),
            fontSize: 15,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _EmbossedStatChip extends StatelessWidget {
  const _EmbossedStatChip({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: const Color(0xFFE5B95C).withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label.toUpperCase(),
            style: FlightyTextStyles.monoCaption.copyWith(
              color: const Color(0xFFE5B95C),
              fontSize: 9,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFFF6F8FC),
            ),
          ),
        ],
      ),
    );
  }
}

class _YearChoicePill extends StatelessWidget {
  const _YearChoicePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? FlightyColors.amber.withValues(alpha: 0.2)
          : FlightyColors.surfaceElevated,
      borderRadius: BorderRadius.circular(999),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? FlightyColors.amber : FlightyColors.border,
              width: selected ? 1.3 : 1.0,
            ),
          ),
          child: Text(
            label,
            style: FlightyTextStyles.monoPill.copyWith(
              fontSize: 11.5,
              color:
                  selected ? FlightyColors.amber : FlightyColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _PassportWatermarkPainter extends CustomPainter {
  const _PassportWatermarkPainter({required this.strokeColor});

  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final center = Offset(size.width * 0.86, size.height * 0.28);
    final radius = math.min(size.width, size.height) * 0.42;

    canvas.drawCircle(center, radius, paint);
    canvas.drawCircle(center, radius * 0.68, paint);
    canvas.drawOval(
      Rect.fromCenter(
        center: center,
        width: radius * 0.9,
        height: radius * 2.0,
      ),
      paint,
    );
    canvas.drawLine(
      Offset(center.dx - radius, center.dy),
      Offset(center.dx + radius, center.dy),
      paint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - radius),
      Offset(center.dx, center.dy + radius),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _PassportWatermarkPainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor;
}
