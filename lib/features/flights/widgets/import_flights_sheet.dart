import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/l10n/locale_controller.dart';
import '../../../app/theme/flighty_theme.dart';
import '../../../core/utils/bcbp_parser.dart';
import '../../../core/utils/flight_file_decoder.dart';
import '../../../core/utils/flight_notes_importer.dart';
import '../../../core/utils/sqlite_binary_reader.dart';
import '../../../data/remote/google_auth_helper.dart';
import '../../../data/remote/google_docs_feed_service.dart';
import '../../../data/remote/google_feed_parser.dart';
import '../state/flights_controller.dart';

/// Multi-source import modal allowing any user to load their own flight log via:
/// 1. **Google Drive / Device File Picker** (`.docx`, `.txt`, `.md`, `.json` — uses
///    the device's native Drive/Files picker with zero OAuth setup!)
/// 2. **Google Docs / Google Keep URL** (link-shared or OAuth-authenticated)
/// 3. **Pasting plain-text notes, `flighty_backup_v1.json`, or Keep Takeout JSON**
class ImportFlightsSheet extends ConsumerStatefulWidget {
  const ImportFlightsSheet({super.key});

  @override
  ConsumerState<ImportFlightsSheet> createState() => _ImportFlightsSheetState();
}

class _ImportFlightsSheetState extends ConsumerState<ImportFlightsSheet>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // Device / Google Drive file picker state
  bool _isPickingFile = false;
  String? _pickedFileName;
  String? _pickedFileText;
  List<Map<String, Object?>>? _pickedSqliteRows;
  String? _fileError;
  FlightImportResult? _filePreview;

  // Tab 1: Google Docs / Keep URL state
  final TextEditingController _urlController = TextEditingController();
  final TextEditingController _tokenController = TextEditingController();
  final TextEditingController _clientIdController = TextEditingController(
    text: GoogleAuthHelper.envWebClientId,
  );
  ParsedGoogleFeedRef? _parsedUrl;
  bool _isFetchingFeed = false;
  bool _isSigningIn = false;
  bool _showPrivateAuth = false;
  String? _feedError;
  GoogleFeedFetchResult? _fetchedFeed;
  FlightImportResult? _feedPreview;

  // Tab 2: Paste notes / JSON state
  final TextEditingController _pasteController = TextEditingController();
  FlightImportResult? _pastePreview;

  // Shared import options
  bool _includeNotTaken = false;
  bool _replaceExisting = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    final linked = ref.read(flightsControllerProvider).linkedFeedRef;
    if (linked != null) {
      _urlController.text = linked.originalUrl;
      _parsedUrl = linked;
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _urlController.dispose();
    _tokenController.dispose();
    _clientIdController.dispose();
    _pasteController.dispose();
    super.dispose();
  }

  Future<void> _pickDriveOrDeviceFile() async {
    setState(() {
      _isPickingFile = true;
      _fileError = null;
    });

    try {
      // Use FileType.any so Android's Google Drive provider allows picking
      // virtual Google Docs (.docx export), .txt, .md, and .json files.
      final picked = await FilePicker.pickFile(
        dialogTitle: 'Select Flight Log (Google Drive or Device)',
        type: FileType.any,
      );
      if (picked == null) {
        return;
      }

      final bytes = await picked.readAsBytes();
      final now = DateTime.now().toUtc();
      FlightImportResult parsed;
      String? decodedText;
      List<Map<String, Object?>>? sqliteRows;

      if (SqliteBinaryReader.isSqliteBinary(bytes, fileName: picked.name)) {
        sqliteRows = await SqliteBinaryReader.readFlightRows(bytes);
        parsed = ref.read(sqliteDumpImporterProvider).parseRows(
              sqliteRows,
              nowUtc: now,
              includeNotTaken: _includeNotTaken,
            );
      } else if (BcbpParser.isPkpassBytes(bytes, fileName: picked.name)) {
        final legs = BcbpParser.parsePkpassBytes(bytes, nowUtc: now);
        final gc = ref.read(greatCircleEngineProvider);
        parsed = FlightImportResult(
          flights: legs
              .map((l) => l.toFlight(nowUtc: now, greatCircle: gc))
              .toList(growable: false),
          skippedNotTakenCount: 0,
          normalizedAliases: const <String>[],
          unparsedLines: const <String>[],
        );
      } else {
        decodedText = FlightFileDecoder.decode(
          bytes,
          fileName: picked.name,
        );
        if (BcbpParser.looksLikeBcbp(decodedText)) {
          final legs = BcbpParser.parseBarcode(decodedText, nowUtc: now);
          final gc = ref.read(greatCircleEngineProvider);
          parsed = FlightImportResult(
            flights: legs
                .map((l) => l.toFlight(nowUtc: now, greatCircle: gc))
                .toList(growable: false),
            skippedNotTakenCount: 0,
            normalizedAliases: const <String>[],
            unparsedLines: const <String>[],
          );
        } else {
          parsed = ref.read(flightNotesImporterProvider).parse(
                decodedText,
                nowUtc: now,
                includeNotTaken: _includeNotTaken,
              );
        }
      }

      if (!mounted) return;
      setState(() {
        _pickedFileName = picked.name;
        _pickedFileText = decodedText;
        _pickedSqliteRows = sqliteRows;
        _filePreview = parsed;
        if (parsed.flights.isEmpty) {
          _fileError =
              'Loaded "${picked.name}", but no recognizable flights were found (supports notes, .docx, .json, .sql, and .sqlite/.db dumps).';
        }
      });
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() {
        _fileError = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _fileError = 'Could not read selected file: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _isPickingFile = false);
      }
    }
  }

  void _reparsePickedFile() {
    final now = DateTime.now().toUtc();
    if (_pickedSqliteRows != null) {
      setState(() {
        _filePreview = ref.read(sqliteDumpImporterProvider).parseRows(
              _pickedSqliteRows!,
              nowUtc: now,
              includeNotTaken: _includeNotTaken,
            );
      });
      return;
    }
    final text = _pickedFileText;
    if (text == null) return;
    final importer = ref.read(flightNotesImporterProvider);
    setState(() {
      _filePreview = importer.parse(
        text,
        nowUtc: now,
        includeNotTaken: _includeNotTaken,
      );
    });
  }

  void _confirmImportPickedFile() {
    final preview = _filePreview;
    if (preview == null || preview.flights.isEmpty) return;
    final result = ref
        .read(flightsControllerProvider.notifier)
        .importParsedResult(preview, replaceExisting: _replaceExisting);
    if (!mounted) return;
    Navigator.of(context).pop(result);
  }

  void _onUrlChanged(String value) {
    setState(() {
      _parsedUrl = GoogleFeedParser.parseUrl(value);
      _feedError = null;
      _fetchedFeed = null;
      _feedPreview = null;
    });
  }

  void _reparseFetchedFeed() {
    final fetched = _fetchedFeed;
    if (fetched == null) return;
    final importer = ref.read(flightNotesImporterProvider);
    setState(() {
      _feedPreview = importer.parse(
        fetched.plainText,
        nowUtc: DateTime.now().toUtc(),
        includeNotTaken: _includeNotTaken,
      );
    });
  }

  void _updatePastePreview() {
    final importer = ref.read(flightNotesImporterProvider);
    setState(() {
      _pastePreview = importer.parse(
        _pasteController.text,
        nowUtc: DateTime.now().toUtc(),
        includeNotTaken: _includeNotTaken,
      );
    });
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _isSigningIn = true;
      _feedError = null;
    });
    try {
      final token = await GoogleAuthHelper.requestDocsAccessToken(
        webClientId: _clientIdController.text,
      );
      if (!mounted) return;
      setState(() {
        _tokenController.text = token;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _feedError = e.toString().replaceFirst('Bad state: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isSigningIn = false);
      }
    }
  }

  Future<void> _fetchGoogleFeed() async {
    final rawUrl = _urlController.text.trim();
    if (rawUrl.isEmpty) return;

    setState(() {
      _isFetchingFeed = true;
      _feedError = null;
      _fetchedFeed = null;
      _feedPreview = null;
    });

    try {
      final service = ref.read(googleDocsFeedServiceProvider);
      final fetched = await service.fetchFromUrl(
        rawUrl,
        bearerToken: _tokenController.text.trim(),
      );
      final importer = ref.read(flightNotesImporterProvider);
      final parsed = importer.parse(
        fetched.plainText,
        nowUtc: DateTime.now().toUtc(),
        includeNotTaken: _includeNotTaken,
      );
      if (!mounted) return;
      setState(() {
        _fetchedFeed = fetched;
        _feedPreview = parsed;
        if (parsed.flights.isEmpty) {
          _feedError =
              'Document loaded, but no recognizable flight lines were found (expected e.g. "SFO - LHR 2026 Nov").';
        }
      });
    } on GoogleFeedException catch (e) {
      if (!mounted) return;
      setState(() {
        _feedError = e.message;
        if (e.code == GoogleFeedErrorCode.authRequired) {
          _showPrivateAuth = true;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _feedError = 'Failed to fetch feed: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _isFetchingFeed = false);
      }
    }
  }

  void _confirmImportFeed() {
    final fetched = _fetchedFeed;
    if (fetched == null) return;
    final token = _tokenController.text.trim();
    final result = ref
        .read(flightsControllerProvider.notifier)
        .importFromFetchedFeed(
          fetched: fetched,
          bearerToken: token.isEmpty ? null : token,
          includeNotTaken: _includeNotTaken,
          replaceExisting: _replaceExisting,
        );
    if (!mounted) return;
    Navigator.of(context).pop(result);
  }

  void _confirmImportPaste() {
    final result = ref.read(flightsControllerProvider.notifier).importFromText(
          _pasteController.text,
          includeNotTaken: _includeNotTaken,
          replaceExisting: _replaceExisting,
        );
    if (!mounted) return;
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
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
            Text(
              context.l10n.importTitle,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: FlightyColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: FlightyColors.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: FlightyColors.border),
              ),
              child: TabBar(
                controller: _tabController,
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                indicator: BoxDecoration(
                  color: FlightyColors.accentContainer,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: FlightyColors.accent),
                ),
                labelColor: FlightyColors.accent,
                unselectedLabelColor: FlightyColors.textSecondary,
                labelStyle: FlightyTextStyles.monoPill.copyWith(fontSize: 11),
                tabs: <Tab>[
                  Tab(text: context.l10n.importTabFile),
                  Tab(text: context.l10n.importTabUrl),
                  Tab(text: context.l10n.importTabPaste),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: AnimatedBuilder(
                animation: _tabController,
                builder: (BuildContext context, _) {
                  switch (_tabController.index) {
                    case 0:
                      return _buildDriveFileTab();
                    case 1:
                      return _buildGoogleFeedTab();
                    default:
                      return _buildPasteTab();
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDriveFileTab() {
    final preview = _filePreview;
    final canImport = preview != null && preview.flights.isNotEmpty;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Opens your device\'s native file picker — including your signed-in Google Drive on Android/iOS (or browser file dialog on desktop) with zero extra login setup.',
            style: TextStyle(
              fontSize: 12,
              height: 1.45,
              color: FlightyColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: FlightyColors.surfaceElevated,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: FlightyColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                FilledButton.icon(
                  onPressed: _isPickingFile ? null : _pickDriveOrDeviceFile,
                  icon: _isPickingFile
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_to_drive_rounded, size: 20),
                  label: Text(
                    _isPickingFile
                        ? 'Opening Picker...'
                        : 'Browse Google Drive / Device File',
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Supports Google Docs (.docx via Drive), SQLite dumps (.sqlite, .db, .sql), Plain Text (.txt / .md), Google Keep Takeout (.json), and flighty_backup_v1.json.',
                  style: TextStyle(
                    fontSize: 11,
                    color: FlightyColors.textMuted,
                    height: 1.35,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _buildOptionsSwitches(onChanged: _reparsePickedFile),
          if (_fileError != null) ...<Widget>[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: FlightyColors.redContainer,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: FlightyColors.red.withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                _fileError!,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: FlightyColors.textPrimary,
                ),
              ),
            ),
          ],
          if (preview != null) ...<Widget>[
            const SizedBox(height: 10),
            _ImportPreviewCard(
              preview: preview,
              title: _pickedFileName,
            ),
          ],
          if (canImport) ...<Widget>[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _confirmImportPickedFile,
              icon: const Icon(Icons.download_done_rounded),
              label: Text(
                'Import ${preview.flights.length} Flight${preview.flights.length == 1 ? '' : 's'}',
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGoogleFeedTab() {
    final parsed = _parsedUrl;
    final preview = _feedPreview;
    final canImport = preview != null && preview.flights.isNotEmpty;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Paste a Google Docs link (public/link-shared or signed in with Google) to link a refreshable live feed, or paste a Google Keep link.',
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: FlightyColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _urlController,
            onChanged: _onUrlChanged,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              color: FlightyColors.textPrimary,
            ),
            decoration: const InputDecoration(
              labelText: 'Google Docs or Google Keep URL',
              hintText: 'https://docs.google.com/document/d/.../edit',
              prefixIcon: Icon(Icons.link_rounded, size: 18),
            ),
          ),

          if (parsed != null) ...<Widget>[
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: parsed.kind == GoogleFeedKind.googleDocs
                        ? FlightyColors.greenContainer
                        : FlightyColors.amberContainer,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: (parsed.kind == GoogleFeedKind.googleDocs
                              ? FlightyColors.green
                              : FlightyColors.amber)
                          .withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    parsed.kind == GoogleFeedKind.googleDocs
                        ? 'GOOGLE DOC DETECTED${parsed.tabId != null ? ' · TAB ${parsed.tabId}' : ''}'
                        : 'GOOGLE KEEP NOTE DETECTED',
                    style: FlightyTextStyles.monoPill.copyWith(
                      fontSize: 10,
                      color: parsed.kind == GoogleFeedKind.googleDocs
                          ? FlightyColors.green
                          : FlightyColors.amber,
                    ),
                  ),
                ),
              ],
            ),
          ],

          if (parsed?.kind == GoogleFeedKind.googleKeep) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: FlightyColors.amberContainer,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: FlightyColors.amber.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'GOOGLE KEEP LIMITATION',
                    style: FlightyTextStyles.monoCaption.copyWith(
                      color: FlightyColors.amber,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Google restricts the Keep API to Workspace Enterprise service accounts (no personal login or link-sharing). Fastest options:\n'
                    '1. In Google Keep, tap ⋮ → "Copy to Google Docs", then pick that Doc in the "Drive / File" tab or paste its link here.\n'
                    '2. Or paste the note text (or Takeout Keep .json) in the "Paste" tab.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: FlightyColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 10),

          InkWell(
            onTap: () => setState(() => _showPrivateAuth = !_showPrivateAuth),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: <Widget>[
                  Icon(
                    _showPrivateAuth
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 18,
                    color: FlightyColors.accent,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'PRIVATE DOC AUTH (GOOGLE SIGN-IN / TOKEN)',
                    style: FlightyTextStyles.monoCaption.copyWith(
                      color: FlightyColors.accent,
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (_showPrivateAuth) ...<Widget>[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: FlightyColors.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: FlightyColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: _isSigningIn ? null : _signInWithGoogle,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: FlightyColors.textPrimary,
                      side: BorderSide(color: FlightyColors.border),
                    ),
                    icon: _isSigningIn
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.login_rounded, size: 17),
                    label: Text(
                      _isSigningIn
                          ? 'Signing in...'
                          : 'Sign in with Google (documents.readonly)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _clientIdController,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Web OAuth Client ID (optional, for Web GIS)',
                      hintText: 'xxxx.apps.googleusercontent.com',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _tokenController,
                    obscureText: true,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Or paste OAuth2 Bearer Access Token',
                      hintText: 'ya29.a0...',
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],

          _buildOptionsSwitches(onChanged: _reparseFetchedFeed),

          if (_feedError != null) ...<Widget>[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: FlightyColors.redContainer,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: FlightyColors.red.withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                _feedError!,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: FlightyColors.textPrimary,
                ),
              ),
            ),
          ],

          if (preview != null) ...<Widget>[
            const SizedBox(height: 10),
            _ImportPreviewCard(
              preview: preview,
              title: _fetchedFeed?.documentTitle,
            ),
          ],

          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: (_isFetchingFeed || parsed == null)
                      ? null
                      : _fetchGoogleFeed,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: FlightyColors.accent,
                    side: BorderSide(color: FlightyColors.accent),
                  ),
                  icon: _isFetchingFeed
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.cloud_download_outlined, size: 18),
                  label: Text(_isFetchingFeed ? 'Fetching...' : 'Fetch & Preview'),
                ),
              ),
              if (canImport) ...<Widget>[
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _confirmImportFeed,
                    icon: const Icon(Icons.download_done_rounded, size: 18),
                    label: Text('Import (${preview.flights.length})'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPasteTab() {
    final preview = _pastePreview;
    final canImport = preview != null && preview.flights.isNotEmpty;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Paste plain-text flight notes (e.g. "SFO - LHR 2026 Nov"), a SQLite .sql dump, a Google Keep Takeout .json note, or a flighty_backup_v1.json export.',
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: FlightyColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _pasteController,
            maxLines: 7,
            minLines: 5,
            onChanged: (_) => _updatePastePreview(),
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 13,
              color: FlightyColors.textPrimary,
            ),
            decoration: const InputDecoration(
              hintText: 'SFO - LHR 2025 Sep\nLHR - SFO 2025 Sep\n...',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 8),
          _buildOptionsSwitches(onChanged: _updatePastePreview),
          if (preview != null &&
              _pasteController.text.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            _ImportPreviewCard(preview: preview),
          ],
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: canImport ? _confirmImportPaste : null,
            icon: const Icon(Icons.download_done_rounded),
            label: Text(
              canImport
                  ? 'Import ${preview.flights.length} Flight${preview.flights.length == 1 ? '' : 's'}'
                  : 'Paste Notes or JSON to Import',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionsSwitches({required VoidCallback onChanged}) {
    return Column(
      children: <Widget>[
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: const Text(
            'Include "Not taken" flights',
            style: TextStyle(fontSize: 13),
          ),
          value: _includeNotTaken,
          onChanged: (bool val) {
            setState(() => _includeNotTaken = val);
            onChanged();
          },
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: const Text(
            'Replace existing flights',
            style: TextStyle(fontSize: 13),
          ),
          value: _replaceExisting,
          onChanged: (bool val) {
            setState(() => _replaceExisting = val);
          },
        ),
      ],
    );
  }
}

class _ImportPreviewCard extends StatelessWidget {
  const _ImportPreviewCard({
    required this.preview,
    this.title,
  });

  final FlightImportResult preview;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final canImport = preview.flights.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: FlightyColors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: (canImport ? FlightyColors.green : FlightyColors.amber)
              .withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (title != null && title!.isNotEmpty) ...<Widget>[
            Text(
              'SOURCE: ${title!.toUpperCase()}',
              style: FlightyTextStyles.monoCaption.copyWith(
                color: FlightyColors.accent,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
          ],
          Text(
            '${preview.flights.length} FLIGHTS PARSED · ${preview.totalMiles.round()} MI',
            style: FlightyTextStyles.monoPill.copyWith(
              color: canImport ? FlightyColors.green : FlightyColors.amber,
            ),
          ),
          if (preview.skippedNotTakenCount > 0) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              'Skipped ${preview.skippedNotTakenCount} "Not taken" entries',
              style: TextStyle(
                fontSize: 12,
                color: FlightyColors.textSecondary,
              ),
            ),
          ],
          if (preview.normalizedAliases.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              'Auto-normalized codes: ${preview.normalizedAliases.join(', ')}',
              style: TextStyle(
                fontSize: 12,
                color: FlightyColors.accent,
              ),
            ),
          ],
          if (preview.unparsedLines.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              'Ignored ${preview.unparsedLines.length} unrecognized line(s)',
              style: TextStyle(
                fontSize: 12,
                color: FlightyColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
