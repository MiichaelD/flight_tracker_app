import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/l10n/locale_controller.dart';
import '../../../app/theme/flighty_theme.dart';
import '../../../core/data/airport_directory.dart';
import '../../../core/math/geo_point.dart';
import '../../../core/utils/flight_schedule_inferrer.dart';
import '../state/flights_controller.dart';

/// Quick trip/flight entry sheet supporting optional departure time and
/// one-tap inference from the flight number & route.
class AddFlightSheet extends ConsumerStatefulWidget {
  const AddFlightSheet({super.key});

  @override
  ConsumerState<AddFlightSheet> createState() => _AddFlightSheetState();
}

class _AddFlightSheetState extends ConsumerState<AddFlightSheet> {
  final _airlineController = TextEditingController();
  final _numberController = TextEditingController();
  final _originController = TextEditingController(text: 'SFO');
  final _destController = TextEditingController(text: 'LHR');
  final _gateController = TextEditingController();
  final _terminalController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime _selectedDateUtc = DateTime.now().toUtc();
  TimeOfDay? _optionalTimeUtc;
  int? _durationMinutes;
  String? _inferredAircraft;
  String? _inferenceBanner;

  @override
  void dispose() {
    _airlineController.dispose();
    _numberController.dispose();
    _originController.dispose();
    _destController.dispose();
    _gateController.dispose();
    _terminalController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  /// Parses combined inputs like "BA286" typed into either Airline or Flight # field.
  (String, String) _normalizedIdentifier() {
    var airline = _airlineController.text.trim().toUpperCase();
    var number = _numberController.text.trim().toUpperCase();

    final combined = RegExp(r'^([A-Z]{2})\s*([0-9]{1,4}[A-Z]?)$');
    if (airline.isEmpty && combined.hasMatch(number)) {
      final m = combined.firstMatch(number)!;
      airline = m.group(1)!;
      number = m.group(2)!;
    } else if (number.isEmpty && combined.hasMatch(airline)) {
      final m = combined.firstMatch(airline)!;
      airline = m.group(1)!;
      number = m.group(2)!;
    }
    return (airline, number);
  }

  void _inferFromFlightNumber() {
    final (airline, number) = _normalizedIdentifier();
    final inferrer = FlightScheduleInferrer(
      greatCircle: ref.read(greatCircleEngineProvider),
    );
    final inferred = inferrer.infer(
      airlineCode: airline,
      flightNumber: number,
      originIata: _originController.text,
      destinationIata: _destController.text,
    );

    if (inferred == null) {
      setState(() {
        _inferenceBanner =
            'Enter a flight number (e.g. BA 286) or valid 3-letter origin & destination to infer time & duration.';
      });
      return;
    }

    setState(() {
      if (airline.isNotEmpty) _airlineController.text = airline;
      if (number.isNotEmpty) _numberController.text = number;
      if (inferred.originIata != null) {
        _originController.text = inferred.originIata!;
      }
      if (inferred.destinationIata != null) {
        _destController.text = inferred.destinationIata!;
      }
      if (inferred.terminal != null && _terminalController.text.trim().isEmpty) {
        _terminalController.text = inferred.terminal!;
      }
      _optionalTimeUtc = TimeOfDay(
        hour: inferred.departureHourUtc,
        minute: inferred.departureMinuteUtc,
      );
      _durationMinutes = inferred.durationMinutes;
      _inferredAircraft = inferred.aircraftModel;
      _inferenceBanner = inferred.sourceLabel;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDateUtc,
      firstDate: DateTime(1990),
      lastDate: DateTime(2040),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedDateUtc = DateTime.utc(picked.year, picked.month, picked.day);
    });
  }

  Future<void> _pickOptionalTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _optionalTimeUtc ?? const TimeOfDay(hour: 15, minute: 0),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _optionalTimeUtc = picked;
    });
  }

  void _save() {
    final (airline, number) = _normalizedIdentifier();
    final origin = AirportDirectory.resolve(_originController.text);
    final dest = AirportDirectory.resolve(_destController.text);

    // If the user didn't pick a time, default to noon UTC for date-only trips
    // and infer block duration cleanly from the great-circle distance.
    final hour = _optionalTimeUtc?.hour ?? 12;
    final minute = _optionalTimeUtc?.minute ?? 0;
    final departure = DateTime.utc(
      _selectedDateUtc.year,
      _selectedDateUtc.month,
      _selectedDateUtc.day,
      hour,
      minute,
    );

    final gc = ref.read(greatCircleEngineProvider);
    final inferrer = FlightScheduleInferrer(greatCircle: gc);
    final estimatedDurationMins = _durationMinutes ??
        inferrer.estimateBlockMinutes(
          (origin.countryCode == 'XX' || dest.countryCode == 'XX')
              ? 0
              : gc.distanceMiles(
                  GeoPoint.fromAirport(origin),
                  GeoPoint.fromAirport(dest),
                ),
        );

    ref.read(flightsControllerProvider.notifier).addCustomFlight(
          airlineCode: airline,
          flightNumber: number,
          origin: origin,
          destination: dest,
          departureUtc: departure,
          duration: Duration(minutes: estimatedDurationMins),
          gate: _gateController.text,
          terminal: _terminalController.text,
          aircraftModel: _inferredAircraft,
          notes: _notesController.text,
        );

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final timeLabel = _optionalTimeUtc == null
        ? l10n.addFlightTimeOptional
        : '${_optionalTimeUtc!.hour.toString().padLeft(2, '0')}:${_optionalTimeUtc!.minute.toString().padLeft(2, '0')}Z';

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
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
                Expanded(
                  child: Text(
                    l10n.addFlightTitle,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: FlightyColors.textPrimary,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _inferFromFlightNumber,
                  icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                  label: Text(l10n.addFlightInferFromNumber),
                ),
              ],
            ),
            if (_inferenceBanner != null) ...<Widget>[
              const SizedBox(height: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: FlightyColors.accentContainer,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: FlightyColors.accent.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  _inferenceBanner!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: FlightyColors.textPrimary,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _airlineController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      labelText: l10n.addFlightAirlineOpt,
                      hintText: 'BA',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _numberController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      labelText: l10n.addFlightNumberOpt,
                      hintText: '286 or BA 286',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _originController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      labelText: l10n.addFlightOriginIata,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _destController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      labelText: l10n.addFlightDestIata,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              l10n.addFlightDateTimeHeader,
              style: FlightyTextStyles.monoCaption,
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: FlightyColors.textPrimary,
                      side: const BorderSide(color: FlightyColors.border),
                    ),
                    icon: const Icon(Icons.calendar_today_rounded, size: 16),
                    label: Text(
                      DateFormat('yyyy-MM-dd').format(_selectedDateUtc),
                      style: FlightyTextStyles.monoPill,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickOptionalTime,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _optionalTimeUtc != null
                          ? FlightyColors.accent
                          : FlightyColors.textSecondary,
                      side: BorderSide(
                        color: _optionalTimeUtc != null
                            ? FlightyColors.accent
                            : FlightyColors.border,
                      ),
                    ),
                    icon: const Icon(Icons.schedule_rounded, size: 16),
                    label: Text(
                      timeLabel,
                      style: FlightyTextStyles.monoPill,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (_optionalTimeUtc != null)
                  IconButton(
                    tooltip: 'Clear time',
                    onPressed: () => setState(() => _optionalTimeUtc = null),
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: FlightyColors.textMuted,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _terminalController,
                    decoration:
                        const InputDecoration(labelText: 'Terminal (opt)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _gateController,
                    decoration: const InputDecoration(labelText: 'Gate (opt)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _notesController,
              maxLines: 2,
              minLines: 1,
              decoration: const InputDecoration(
                labelText: 'Comments / Notes (optional)',
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.addFlightSave),
            ),
          ],
        ),
      ),
    );
  }
}
