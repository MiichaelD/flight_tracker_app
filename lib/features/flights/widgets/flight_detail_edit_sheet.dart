import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/l10n/locale_controller.dart';
import '../../../app/theme/flighty_theme.dart';
import '../../../core/data/airport_directory.dart';
import '../../../core/math/geo_point.dart';
import '../../../core/utils/wallet_launcher.dart';
import '../../../domain/models/models.dart';
import '../state/flights_controller.dart';
import 'status_pill.dart';

/// Full detail viewer & editor for a tracked/logged flight, allowing the user
/// to inspect airport metadata, read/edit comments, modify any field, or delete
/// the entry.
class FlightDetailEditSheet extends ConsumerStatefulWidget {
  const FlightDetailEditSheet({
    super.key,
    required this.flight,
  });

  final Flight flight;

  @override
  ConsumerState<FlightDetailEditSheet> createState() =>
      _FlightDetailEditSheetState();
}

class _FlightDetailEditSheetState extends ConsumerState<FlightDetailEditSheet> {
  late final TextEditingController _airlineCtrl;
  late final TextEditingController _numberCtrl;
  late final TextEditingController _originCtrl;
  late final TextEditingController _destCtrl;
  late final TextEditingController _aircraftModelCtrl;
  late final TextEditingController _tailCtrl;
  late final TextEditingController _depTermCtrl;
  late final TextEditingController _depGateCtrl;
  late final TextEditingController _arrTermCtrl;
  late final TextEditingController _arrGateCtrl;
  late final TextEditingController _baggageCtrl;
  late final TextEditingController _seatCtrl;
  late final TextEditingController _pnrCtrl;
  late final TextEditingController _notesCtrl;

  late DateTime _departureUtc;
  late int _durationMinutes;
  late bool _isArchived;
  late bool _isCanceled;

  @override
  void initState() {
    super.initState();
    final f = widget.flight;
    _airlineCtrl = TextEditingController(
      text: f.airlineCode == 'LOG' ? '' : f.airlineCode,
    );
    _numberCtrl = TextEditingController(
      text: f.airlineCode == 'LOG' ? '' : f.flightNumber,
    );
    _originCtrl = TextEditingController(text: f.origin.iataCode);
    _destCtrl = TextEditingController(text: f.destination.iataCode);
    _aircraftModelCtrl = TextEditingController(text: f.aircraft?.model ?? '');
    _tailCtrl = TextEditingController(text: f.aircraft?.tailNumber ?? '');
    _depTermCtrl =
        TextEditingController(text: f.logistics.departureTerminal ?? '');
    _depGateCtrl = TextEditingController(text: f.logistics.departureGate ?? '');
    _arrTermCtrl =
        TextEditingController(text: f.logistics.arrivalTerminal ?? '');
    _arrGateCtrl = TextEditingController(text: f.logistics.arrivalGate ?? '');
    _baggageCtrl =
        TextEditingController(text: f.logistics.baggageCarousel ?? '');
    _seatCtrl = TextEditingController(text: f.passenger?.seatNumber ?? '');
    _pnrCtrl = TextEditingController(text: f.passenger?.confirmationCode ?? '');
    _notesCtrl = TextEditingController(
      text: f.passenger?.notes ?? f.status.disruptionDetails ?? '',
    );

    _departureUtc = f.schedule.scheduledDeparture.toUtc();
    _durationMinutes =
        f.schedule.scheduledDuration.inMinutes.clamp(30, 1200);
    _isArchived = f.isArchived;
    _isCanceled = f.status.isCanceled;
  }

  @override
  void dispose() {
    _airlineCtrl.dispose();
    _numberCtrl.dispose();
    _originCtrl.dispose();
    _destCtrl.dispose();
    _aircraftModelCtrl.dispose();
    _tailCtrl.dispose();
    _depTermCtrl.dispose();
    _depGateCtrl.dispose();
    _arrTermCtrl.dispose();
    _arrGateCtrl.dispose();
    _baggageCtrl.dispose();
    _seatCtrl.dispose();
    _pnrCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  String? _nullIfEmpty(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<void> _pickDepartureDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _departureUtc,
      firstDate: DateTime(1990),
      lastDate: DateTime(2040),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _departureUtc = DateTime.utc(
        picked.year,
        picked.month,
        picked.day,
        _departureUtc.hour,
        _departureUtc.minute,
      );
    });
  }

  Future<void> _pickDepartureTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _departureUtc.hour,
        minute: _departureUtc.minute,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _departureUtc = DateTime.utc(
        _departureUtc.year,
        _departureUtc.month,
        _departureUtc.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  void _saveChanges() {
    final orig = AirportDirectory.resolve(
      _originCtrl.text.trim().isEmpty
          ? widget.flight.origin.iataCode
          : _originCtrl.text,
    );
    final dest = AirportDirectory.resolve(
      _destCtrl.text.trim().isEmpty
          ? widget.flight.destination.iataCode
          : _destCtrl.text,
    );

    final airline = _airlineCtrl.text.trim().isEmpty
        ? 'LOG'
        : _airlineCtrl.text.trim().toUpperCase();
    final number = _numberCtrl.text.trim().isEmpty
        ? widget.flight.flightNumber
        : _numberCtrl.text.trim();

    final arrivalUtc = _departureUtc.add(Duration(minutes: _durationMinutes));
    final notes = _nullIfEmpty(_notesCtrl.text);

    final aircraftModel = _nullIfEmpty(_aircraftModelCtrl.text);
    final tailNumber = _nullIfEmpty(_tailCtrl.text);
    final updatedAircraft = (aircraftModel != null || tailNumber != null)
        ? (widget.flight.aircraft ??
                Aircraft(model: aircraftModel ?? 'Commercial Jet'))
            .copyWith(
            model: aircraftModel ?? widget.flight.aircraft?.model ?? 'Jet',
            tailNumber: tailNumber,
          )
        : widget.flight.aircraft;

    final updatedLogistics = widget.flight.logistics.copyWith(
      departureTerminal: _nullIfEmpty(_depTermCtrl.text),
      departureGate: _nullIfEmpty(_depGateCtrl.text),
      arrivalTerminal: _nullIfEmpty(_arrTermCtrl.text),
      arrivalGate: _nullIfEmpty(_arrGateCtrl.text),
      baggageCarousel: _nullIfEmpty(_baggageCtrl.text),
    );

    final updatedPassenger = PassengerInfo(
      seatNumber: _nullIfEmpty(_seatCtrl.text),
      cabinClass: widget.flight.passenger?.cabinClass,
      confirmationCode: _nullIfEmpty(_pnrCtrl.text),
      boardingPassBarcode: widget.flight.passenger?.boardingPassBarcode,
      notes: notes,
    );

    final updatedStatus = widget.flight.status.copyWith(
      isCanceled: _isCanceled,
      pillLabel: _isCanceled
          ? 'Not Taken'
          : (_isArchived ? 'Arrived' : widget.flight.status.pillLabel),
      severity: _isCanceled
          ? StatusSeverity.critical
          : widget.flight.status.severity,
      disruptionDetails: notes,
      updatedAt: DateTime.now().toUtc(),
    );

    final updatedFlight = widget.flight.copyWith(
      airlineCode: airline,
      flightNumber: number,
      origin: orig,
      destination: dest,
      aircraft: updatedAircraft,
      schedule: widget.flight.schedule.copyWith(
        scheduledDeparture: _departureUtc,
        scheduledArrival: arrivalUtc,
        estimatedDeparture: _departureUtc,
        estimatedArrival: arrivalUtc,
      ),
      logistics: updatedLogistics,
      status: updatedStatus,
      passenger: updatedPassenger,
      isArchived: _isArchived,
    );

    ref.read(flightsControllerProvider.notifier).updateFlight(updatedFlight);
    Navigator.of(context).pop('saved');
  }

  Future<void> _confirmDelete() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: FlightyColors.surface,
          title: Text(l10n.deleteFlightTitle),
          content: Text(
            l10n.deleteFlightPrompt(
              widget.flight.routeLabel,
              DateFormat('MMM yyyy', l10n.localeName).format(_departureUtc),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.actionCancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: FlightyColors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.actionDelete),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      ref.read(flightsControllerProvider.notifier).deleteFlight(widget.flight.id);
      Navigator.of(context).pop('deleted');
    }
  }

  @override
  Widget build(BuildContext context) {
    final previewOrigin = AirportDirectory.resolve(
      _originCtrl.text.trim().isEmpty
          ? widget.flight.origin.iataCode
          : _originCtrl.text,
    );
    final previewDest = AirportDirectory.resolve(
      _destCtrl.text.trim().isEmpty
          ? widget.flight.destination.iataCode
          : _destCtrl.text,
    );
    final gc = ref.read(greatCircleEngineProvider);
    final miles = (previewOrigin.countryCode == 'XX' ||
            previewDest.countryCode == 'XX')
        ? (widget.flight.distanceMiles ?? 0.0)
        : gc.distanceMiles(
            GeoPoint.fromAirport(previewOrigin),
            GeoPoint.fromAirport(previewDest),
          );
    final km = miles * 1.609344;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 14,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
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

            // Route Header Summary (pinned at top)
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '${previewOrigin.iataCode} → ${previewDest.iataCode}',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: FlightyColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${previewOrigin.city} to ${previewDest.city} · ${miles.round()} mi (${km.round()} km)',
                        style: TextStyle(
                          fontSize: 12,
                          color: FlightyColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: context.l10n.tooltipOpenWallet,
                  onPressed: () async {
                    final ok = await WalletLauncher.openWallet();
                    if (!ok && context.mounted) {
                      ScaffoldMessenger.of(context)
                        ..clearSnackBars()
                        ..showSnackBar(
                          SnackBar(
                            content: Text(context.l10n.snackWalletOpenFailed),
                          ),
                        );
                    }
                  },
                  icon: Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 20,
                    color: FlightyColors.amber,
                  ),
                ),
                StatusPill(
                  label: _isCanceled
                      ? 'Not Taken'
                      : widget.flight.status.pillLabel,
                  severity: _isCanceled
                      ? StatusSeverity.critical
                      : widget.flight.status.severity,
                ),
              ],
            ),

            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // Scrollable form fields
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // Comments / Notes (Prominent at top!)
                    Text(
                      'COMMENTS & NOTES',
                      style: FlightyTextStyles.monoCaption,
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _notesCtrl,
                      maxLines: 3,
                      minLines: 2,
                      decoration: const InputDecoration(
                        hintText:
                            'Add flight comments, seat impressions, or reason if not taken...',
                      ),
                    ),

                    const SizedBox(height: 16),
                    Text(
                      'FLIGHT IDENTIFIER & ROUTE',
                      style: FlightyTextStyles.monoCaption,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            controller: _airlineCtrl,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(
                              labelText: 'Airline (e.g. BA)',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _numberCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Flight # (e.g. 286)',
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
                            controller: _originCtrl,
                            textCapitalization: TextCapitalization.characters,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: 'Origin IATA',
                              helperText: previewOrigin.name,
                              helperMaxLines: 1,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _destCtrl,
                            textCapitalization: TextCapitalization.characters,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: 'Dest IATA',
                              helperText: previewDest.name,
                              helperMaxLines: 1,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),
                    Text(
                      'SCHEDULE (UTC)',
                      style: FlightyTextStyles.monoCaption,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickDepartureDate,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: FlightyColors.textPrimary,
                              side:
                                  BorderSide(color: FlightyColors.border),
                            ),
                            icon: const Icon(
                              Icons.calendar_today_rounded,
                              size: 16,
                            ),
                            label: Text(
                              DateFormat('yyyy-MM-dd').format(_departureUtc),
                              style: FlightyTextStyles.monoPill,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickDepartureTime,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: FlightyColors.textPrimary,
                              side:
                                  BorderSide(color: FlightyColors.border),
                            ),
                            icon: const Icon(Icons.schedule_rounded, size: 16),
                            label: Text(
                              '${DateFormat('HH:mm').format(_departureUtc)}Z',
                              style: FlightyTextStyles.monoPill,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          'BLOCK DURATION',
                          style: FlightyTextStyles.monoCaption,
                        ),
                        Text(
                          '${_durationMinutes ~/ 60}h ${(_durationMinutes % 60).toString().padLeft(2, '0')}m',
                          style: FlightyTextStyles.monoPill.copyWith(
                            color: FlightyColors.accent,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      min: 30,
                      max: 1080,
                      divisions: 70,
                      value: _durationMinutes.clamp(30, 1080).toDouble(),
                      onChanged: (v) =>
                          setState(() => _durationMinutes = v.round()),
                    ),

                    const SizedBox(height: 10),
                    Text(
                      'AIRCRAFT, GATES & BOOKING',
                      style: FlightyTextStyles.monoCaption,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _aircraftModelCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Aircraft Model',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _tailCtrl,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(
                              labelText: 'Tail #',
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
                            controller: _depTermCtrl,
                            decoration:
                                const InputDecoration(labelText: 'Dep Term'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _depGateCtrl,
                            decoration:
                                const InputDecoration(labelText: 'Dep Gate'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _arrGateCtrl,
                            decoration:
                                const InputDecoration(labelText: 'Arr Gate'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            controller: _seatCtrl,
                            textCapitalization: TextCapitalization.characters,
                            decoration:
                                const InputDecoration(labelText: 'Seat'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _pnrCtrl,
                            textCapitalization: TextCapitalization.characters,
                            decoration:
                                const InputDecoration(labelText: 'PNR / Ref'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _baggageCtrl,
                            decoration:
                                const InputDecoration(labelText: 'Belt'),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Completed / Logbook Entry',
                        style: TextStyle(fontSize: 13),
                      ),
                      value: _isArchived,
                      onChanged: (v) => setState(() => _isArchived = v),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Not Taken / Canceled',
                        style: TextStyle(fontSize: 13),
                      ),
                      value: _isCanceled,
                      onChanged: (v) => setState(() => _isCanceled = v),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // Pinned Delete & Save Changes action bar
            Row(
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: _confirmDelete,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: FlightyColors.red,
                    side: BorderSide(
                      color: FlightyColors.red.withValues(alpha: 0.5),
                    ),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Delete'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _saveChanges,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Save Changes'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
