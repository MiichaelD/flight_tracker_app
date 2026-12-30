import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/l10n/locale_controller.dart';
import '../../../app/theme/flighty_theme.dart';
import '../../../core/data/airport_directory.dart';
import '../../../core/utils/barcode_image_decoder.dart';
import '../../../core/utils/bcbp_parser.dart';
import '../../../core/utils/flight_notes_importer.dart';
import '../../../core/utils/wallet_launcher.dart';
import '../state/flights_controller.dart';

/// Offline boarding pass importer & confirmation modal supporting:
/// - Boarding pass screenshots / photos (Aztec, QR, PDF417 via browser `BarcodeDetector`)
/// - `.pkpass` Wallet archives (`pass.json` + embedded IATA BCBP)
/// - Pasted raw IATA Resolution 792 BCBP barcode strings (`M1...`)
/// - Android Share-Sheet (`ACTION_SEND`) incoming payloads
class BoardingPassSheet extends ConsumerStatefulWidget {
  const BoardingPassSheet({
    super.key,
    this.initialPayload,
  });

  final SharedBoardingPassPayload? initialPayload;

  @override
  ConsumerState<BoardingPassSheet> createState() => _BoardingPassSheetState();
}

class _BoardingPassSheetState extends ConsumerState<BoardingPassSheet> {
  final TextEditingController _pasteController = TextEditingController();
  bool _isDecodingFile = false;
  String? _statusError;
  String? _sourceFileName;
  List<ParsedBoardingPassLeg> _parsedLegs = const <ParsedBoardingPassLeg>[];

  @override
  void initState() {
    super.initState();
    final initial = widget.initialPayload;
    if (initial != null && !initial.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _ingestSharedPayload(initial);
      });
    }
  }

  @override
  void dispose() {
    _pasteController.dispose();
    super.dispose();
  }

  Future<void> _ingestSharedPayload(SharedBoardingPassPayload payload) async {
    if (payload.bytes != null && payload.bytes!.isNotEmpty) {
      await _decodePickedBytes(
        payload.bytes!,
        fileName: payload.fileName ?? 'shared_boarding_pass',
      );
      return;
    }
    if (payload.text != null && payload.text!.trim().isNotEmpty) {
      _pasteController.text = payload.text!.trim();
      _parseRawText(payload.text!.trim());
    }
  }

  void _parseRawText(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _parsedLegs = const <ParsedBoardingPassLeg>[];
        _statusError = null;
      });
      return;
    }
    final legs = BcbpParser.parseBarcode(
      trimmed,
      nowUtc: DateTime.now().toUtc(),
    );
    setState(() {
      _parsedLegs = legs;
      _statusError = legs.isEmpty ? context.l10n.boardingPassInvalidError : null;
    });
  }

  Future<void> _pickBoardingPassFile() async {
    setState(() {
      _isDecodingFile = true;
      _statusError = null;
    });
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: context.l10n.boardingPassPickFileCta,
        type: FileType.any,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      await _decodePickedBytes(bytes, fileName: picked.name);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusError = '$e';
      });
    } finally {
      if (mounted) {
        setState(() => _isDecodingFile = false);
      }
    }
  }

  Future<void> _decodePickedBytes(
    Uint8List bytes, {
    required String fileName,
  }) async {
    final l10n = context.l10n;
    final nowUtc = DateTime.now().toUtc();

    // 1) .pkpass ZIP archive
    if (BcbpParser.isPkpassBytes(bytes, fileName: fileName)) {
      try {
        final legs = BcbpParser.parsePkpassBytes(bytes, nowUtc: nowUtc);
        if (!mounted) return;
        setState(() {
          _sourceFileName = fileName;
          _parsedLegs = legs;
          _statusError = legs.isEmpty ? l10n.boardingPassInvalidError : null;
          if (legs.isNotEmpty && BcbpParser.looksLikeBcbp(legs.first.rawBarcode)) {
            _pasteController.text = legs.first.rawBarcode;
          }
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _sourceFileName = fileName;
          _parsedLegs = const <ParsedBoardingPassLeg>[];
          _statusError = '$e';
        });
      }
      return;
    }

    // 2) Image screenshot / photo -> native browser BarcodeDetector
    final lower = fileName.toLowerCase();
    final isImage = lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.webp') ||
        _looksLikeImageBytes(bytes);

    if (isImage) {
      final mime = lower.endsWith('.jpg') || lower.endsWith('.jpeg')
          ? 'image/jpeg'
          : (lower.endsWith('.webp') ? 'image/webp' : 'image/png');
      final decoded = await BarcodeImageDecoder.decodeImageBytes(
        bytes,
        mimeType: mime,
      );
      if (!mounted) return;

      if (decoded.hasBarcodes) {
        for (final value in decoded.rawValues) {
          final legs = BcbpParser.parseBarcode(value, nowUtc: nowUtc);
          if (legs.isNotEmpty) {
            setState(() {
              _sourceFileName = fileName;
              _pasteController.text = value;
              _parsedLegs = legs;
              _statusError = null;
            });
            return;
          }
        }
        setState(() {
          _sourceFileName = fileName;
          _pasteController.text = decoded.rawValues.first;
          _parsedLegs = const <ParsedBoardingPassLeg>[];
          _statusError = l10n.boardingPassInvalidError;
        });
        return;
      }

      setState(() {
        _sourceFileName = fileName;
        _parsedLegs = const <ParsedBoardingPassLeg>[];
        _statusError = decoded.status == BarcodeDecodeStatus.unsupportedPlatform
            ? l10n.boardingPassImageUnsupported
            : (decoded.errorMessage ?? l10n.boardingPassNoBarcodeInImage);
      });
      return;
    }

    // 3) Plain text file containing BCBP string
    final text = utf8.decode(bytes, allowMalformed: true).trim();
    if (!mounted) return;
    _sourceFileName = fileName;
    _pasteController.text = text;
    _parseRawText(text);
  }

  bool _looksLikeImageBytes(Uint8List bytes) {
    if (bytes.length < 4) return false;
    // PNG: 89 50 4E 47
    if (bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47) {
      return true;
    }
    // JPEG: FF D8 FF
    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      return true;
    }
    // RIFF/WEBP
    if (bytes[0] == 0x52 && bytes[1] == 0x49 && bytes[2] == 0x46 && bytes[3] == 0x46) {
      return true;
    }
    return false;
  }

  Future<void> _adjustLegDate(int index) async {
    final leg = _parsedLegs[index];
    final picked = await showDatePicker(
      context: context,
      initialDate: leg.departureDateUtc,
      firstDate: DateTime(1995),
      lastDate: DateTime(2040),
    );
    if (picked == null || !mounted) return;
    final updated = List<ParsedBoardingPassLeg>.from(_parsedLegs);
    updated[index] = leg.copyWith(
      departureDateUtc: DateTime.utc(
        picked.year,
        picked.month,
        picked.day,
        leg.departureDateUtc.hour,
        leg.departureDateUtc.minute,
      ),
    );
    setState(() => _parsedLegs = updated);
  }

  void _confirmAndLog() {
    if (_parsedLegs.isEmpty) return;
    final nowUtc = DateTime.now().toUtc();
    final greatCircle = ref.read(greatCircleEngineProvider);
    final flights = _parsedLegs
        .map(
          (leg) => leg.toFlight(
            nowUtc: nowUtc,
            greatCircle: greatCircle,
          ),
        )
        .toList(growable: false);

    final importResult = FlightImportResult(
      flights: flights,
      skippedNotTakenCount: 0,
      normalizedAliases: const <String>[],
      unparsedLines: const <String>[],
    );

    final saved = ref
        .read(flightsControllerProvider.notifier)
        .importParsedResult(importResult, replaceExisting: false);

    if (saved.flights.isNotEmpty) {
      ref
          .read(flightsControllerProvider.notifier)
          .selectFlight(saved.flights.first.id);
    }
    if (!mounted) return;
    Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 14, 20, 18 + bottomInset),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.88,
          ),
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

              // Header
              Row(
                children: <Widget>[
                  Icon(
                    Icons.qr_code_scanner_rounded,
                    color: FlightyColors.accent,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.boardingPassTitle,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: FlightyColors.textPrimary,
                          ),
                        ),
                        Text(
                          l10n.boardingPassSubtitle,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: FlightyColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.tooltipOpenWallet,
                    onPressed: () async {
                      final ok = await WalletLauncher.openWallet();
                      if (!ok && context.mounted) {
                        ScaffoldMessenger.of(context)
                          ..clearSnackBars()
                          ..showSnackBar(
                            SnackBar(content: Text(l10n.snackWalletOpenFailed)),
                          );
                      }
                    },
                    icon: Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 20,
                      color: FlightyColors.amber,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      // Pick screenshot / .pkpass CTA
                      FilledButton.tonalIcon(
                        key: const ValueKey<String>('boarding_pass_pick_file'),
                        onPressed: _isDecodingFile ? null : _pickBoardingPassFile,
                        icon: _isDecodingFile
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.upload_file_rounded, size: 18),
                        label: Text(l10n.boardingPassPickFileCta),
                      ),
                      if (_sourceFileName != null) ...<Widget>[
                        const SizedBox(height: 6),
                        Text(
                          _sourceFileName!,
                          style: FlightyTextStyles.monoCaption.copyWith(
                            color: FlightyColors.textSecondary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      const SizedBox(height: 14),

                      // Paste IATA BCBP barcode string
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              l10n.boardingPassPasteLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: FlightyColors.textSecondary,
                              ),
                            ),
                          ),
                          TextButton(
                            key: const ValueKey<String>('boarding_pass_try_sample'),
                            onPressed: () {
                              _pasteController.text = BcbpParser.sampleBcbp;
                              _parseRawText(BcbpParser.sampleBcbp);
                            },
                            child: Text(l10n.boardingPassTrySample),
                          ),
                        ],
                      ),
                      TextField(
                        key: const ValueKey<String>('boarding_pass_paste_input'),
                        controller: _pasteController,
                        maxLines: 2,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
                        decoration: InputDecoration(
                          hintText: l10n.boardingPassPasteHint,
                          suffixIcon: _pasteController.text.isNotEmpty
                              ? IconButton(
                                  onPressed: () {
                                    _pasteController.clear();
                                    _parseRawText('');
                                  },
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                )
                              : null,
                        ),
                        onChanged: _parseRawText,
                      ),

                      if (_statusError != null) ...<Widget>[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: FlightyColors.amberContainer,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: FlightyColors.amber.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Icon(
                                Icons.info_outline_rounded,
                                size: 16,
                                color: FlightyColors.amber,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _statusError!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: FlightyColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      // Parsed flight confirmation cards
                      if (_parsedLegs.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 16),
                        Row(
                          children: <Widget>[
                            Text(
                              l10n.boardingPassParsedHeader,
                              style: FlightyTextStyles.monoCaption.copyWith(
                                color: FlightyColors.green,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.boardingPassDateHint,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: FlightyColors.textMuted,
                                ),
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.right,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        for (var i = 0; i < _parsedLegs.length; i++) ...<Widget>[
                          _ParsedLegConfirmCard(
                            leg: _parsedLegs[i],
                            onTapDate: () => _adjustLegDate(i),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),

              // Confirm & Log CTA
              FilledButton.icon(
                key: const ValueKey<String>('boarding_pass_confirm_btn'),
                onPressed: _parsedLegs.isNotEmpty ? _confirmAndLog : null,
                icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                label: Text(
                  _parsedLegs.length <= 1
                      ? l10n.boardingPassConfirmOne
                      : l10n.boardingPassConfirmMany(_parsedLegs.length),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ParsedLegConfirmCard extends StatelessWidget {
  const _ParsedLegConfirmCard({
    required this.leg,
    required this.onTapDate,
  });

  final ParsedBoardingPassLeg leg;
  final VoidCallback onTapDate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final origin = AirportDirectory.resolve(leg.originIata);
    final dest = AirportDirectory.resolve(leg.destinationIata);
    final dateFmt = leg.hasExplicitTime
        ? DateFormat('MMM d, yyyy · HH:mm', l10n.localeName)
        : DateFormat('MMM d, yyyy', l10n.localeName);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: FlightyColors.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: FlightyColors.green.withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                leg.routeLabel,
                style: FlightyTextStyles.iataCodeCompact.copyWith(fontSize: 18),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: FlightyColors.accentContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  leg.designator,
                  style: FlightyTextStyles.monoPill.copyWith(
                    color: FlightyColors.accent,
                    fontSize: 11.5,
                  ),
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: onTapDate,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: FlightyColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: FlightyColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.calendar_today_rounded,
                        size: 12,
                        color: FlightyColors.accent,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        dateFmt.format(leg.departureDateUtc),
                        style: FlightyTextStyles.monoCaption.copyWith(
                          color: FlightyColors.textPrimary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${origin.city} → ${dest.city}',
            style: TextStyle(
              fontSize: 12,
              color: FlightyColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              if (leg.seatNumber != null)
                _MetaBadge(label: 'SEAT ${leg.seatNumber}'),
              if (leg.cabinClass != null)
                _MetaBadge(label: leg.cabinClass!.toUpperCase()),
              if (leg.confirmationCode != null)
                _MetaBadge(label: 'PNR ${leg.confirmationCode}'),
              if (leg.departureGate != null)
                _MetaBadge(label: 'GATE ${leg.departureGate}'),
              if (leg.departureTerminal != null)
                _MetaBadge(label: 'TERM ${leg.departureTerminal}'),
              if (leg.passengerName != null)
                _MetaBadge(label: leg.passengerName!),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetaBadge extends StatelessWidget {
  const _MetaBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: FlightyColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: FlightyColors.borderSubtle),
      ),
      child: Text(
        label,
        style: FlightyTextStyles.monoCaption.copyWith(
          fontSize: 10,
          color: FlightyColors.textSecondary,
        ),
      ),
    );
  }
}
