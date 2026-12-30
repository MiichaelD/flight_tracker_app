import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/l10n/locale_controller.dart';
import '../../app/theme/flighty_theme.dart';
import '../../domain/models/sync_models.dart';
import '../../l10n/app_localizations.dart';
import '../flights/state/flights_controller.dart';
import 'sync_controller.dart';

/// Bottom sheet letting the user opt in, disable, manually trigger, configure,
/// or clear Google Drive `appDataFolder` cloud backup sync.
class CloudSyncSheet extends ConsumerStatefulWidget {
  const CloudSyncSheet({super.key});

  @override
  ConsumerState<CloudSyncSheet> createState() => _CloudSyncSheetState();
}

class _CloudSyncSheetState extends ConsumerState<CloudSyncSheet> {
  late final TextEditingController _clientIdController;
  bool _clientIdSyncedFromState = false;
  bool _showAdvanced = false;

  @override
  void initState() {
    super.initState();
    final initialClientId = ref.read(syncControllerProvider).webClientId ?? '';
    _clientIdController = TextEditingController(text: initialClientId);
    _clientIdSyncedFromState = initialClientId.isNotEmpty;
  }

  @override
  void dispose() {
    _clientIdController.dispose();
    super.dispose();
  }

  Future<void> _onToggleEnabled(bool nextValue) async {
    final notifier = ref.read(syncControllerProvider.notifier);
    if (nextValue) {
      final outcome = await notifier.enableDriveSync(syncImmediately: true);
      if (!mounted) return;
      _showSnack(outcome.message);
    } else {
      await notifier.disableDriveSync(signOut: false);
      if (!mounted) return;
      _showSnack(context.l10n.cloudSyncDisabledSnack);
    }
  }

  Future<void> _onSyncNow() async {
    final outcome = await ref
        .read(syncControllerProvider.notifier)
        .syncNow(interactive: true);
    if (!mounted) return;
    _showSnack(outcome.message);
  }

  Future<void> _onSignOutAndDisable() async {
    await ref
        .read(syncControllerProvider.notifier)
        .disableDriveSync(signOut: true);
    if (!mounted) return;
    _showSnack(context.l10n.cloudSyncSignedOutSnack);
  }

  Future<void> _onClearCloudBackup() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: FlightyColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: FlightyColors.border),
          ),
          title: Text(l10n.cloudSyncClearDialogTitle),
          content: Text(
            l10n.cloudSyncClearDialogBody,
            style: const TextStyle(
              color: FlightyColors.textSecondary,
              height: 1.4,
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
                foregroundColor: FlightyColors.textPrimary,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.cloudSyncClearDialogConfirm),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    final outcome = await ref
        .read(syncControllerProvider.notifier)
        .clearCloudBackup(disableSyncAfterClear: true);
    if (!mounted) return;
    _showSnack(outcome.message);
  }

  Future<void> _saveWebClientId() async {
    await ref
        .read(syncControllerProvider.notifier)
        .setWebClientId(_clientIdController.text);
    if (!mounted) return;
    _showSnack(
      _clientIdController.text.trim().isEmpty
          ? context.l10n.cloudSyncClientIdCleared
          : context.l10n.cloudSyncClientIdSaved,
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sync = ref.watch(syncControllerProvider);
    final dashboard = ref.watch(flightsControllerProvider);

    if (!_clientIdSyncedFromState &&
        sync.isHydrated &&
        sync.webClientId != null &&
        sync.webClientId!.isNotEmpty &&
        _clientIdController.text.isEmpty) {
      _clientIdController.text = sync.webClientId!;
      _clientIdSyncedFromState = true;
    }

    final statusVisual = _statusVisual(l10n, sync);
    final lastSyncedLabel = sync.status.lastSyncedAt == null
        ? l10n.cloudSyncNever
        : DateFormat('MMM d, y · HH:mm', l10n.localeName)
            .format(sync.status.lastSyncedAt!.toLocal());

    return SafeArea(
      child: Padding(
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
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: FlightyColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Header + status badge
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.cloud_sync_rounded,
                    color: FlightyColors.accent,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.cloudSyncTitle,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: FlightyColors.textPrimary,
                          ),
                        ),
                        Text(
                          l10n.cloudSyncSubtitle,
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
                      color: statusVisual.background,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: statusVisual.foreground.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      statusVisual.label,
                      style: FlightyTextStyles.monoPill.copyWith(
                        color: statusVisual.foreground,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Primary opt-in toggle card
              Material(
                color: FlightyColors.surfaceElevated,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: FlightyColors.border),
                ),
                child: Column(
                  children: <Widget>[
                    SwitchListTile(
                      value: sync.isEnabled,
                      onChanged: sync.isBusy ? null : _onToggleEnabled,
                      activeThumbColor: FlightyColors.green,
                      title: Text(
                        l10n.cloudSyncEnableTitle,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: FlightyColors.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        l10n.cloudSyncEnableSubtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: FlightyColors.textSecondary,
                        ),
                      ),
                    ),
                    if (sync.isEnabled) ...<Widget>[
                      const Divider(height: 1),
                      SwitchListTile(
                        value: sync.autoSyncOnChange,
                        onChanged: sync.isBusy
                            ? null
                            : (bool value) => ref
                                .read(syncControllerProvider.notifier)
                                .setAutoSyncOnChange(value),
                        activeThumbColor: FlightyColors.accent,
                        title: Text(
                          l10n.cloudSyncAutoTitle,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: FlightyColors.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          l10n.cloudSyncAutoSubtitle,
                          style: const TextStyle(
                            fontSize: 12,
                            color: FlightyColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Demo mode warning banner
              if (dashboard.isDemoData)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: FlightyColors.amberContainer,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: FlightyColors.amber.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.info_outline_rounded,
                        color: FlightyColors.amber,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.cloudSyncDemoWarning,
                          style: const TextStyle(
                            fontSize: 12,
                            color: FlightyColors.amber,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Status & telemetry card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: FlightyColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: FlightyColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _InfoRow(
                      label: l10n.cloudSyncAccountLabel,
                      value: sync.signedInEmail ??
                          (sync.isAuthenticated
                              ? l10n.cloudSyncConnected
                              : l10n.cloudSyncNotSignedIn),
                    ),
                    const SizedBox(height: 8),
                    _InfoRow(
                      label: l10n.cloudSyncLastSyncedLabel,
                      value: lastSyncedLabel,
                    ),
                    const SizedBox(height: 8),
                    _InfoRow(
                      label: l10n.cloudSyncLocalFlightsLabel,
                      value: dashboard.isDemoData
                          ? l10n.cloudSyncDemoPaused
                          : '${dashboard.flights.length}',
                    ),
                    if (sync.lastMessage != null &&
                        sync.lastMessage!.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 10),
                      const Divider(height: 1),
                      const SizedBox(height: 10),
                      Text(
                        sync.lastMessage!,
                        style: TextStyle(
                          fontSize: 12,
                          color: sync.status.hasError
                              ? FlightyColors.red
                              : FlightyColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Primary Sync Now CTA
              FilledButton.icon(
                onPressed: (!sync.isEnabled ||
                        sync.isBusy ||
                        dashboard.isDemoData)
                    ? null
                    : _onSyncNow,
                icon: sync.isBusy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: FlightyColors.canvas,
                        ),
                      )
                    : const Icon(Icons.sync_rounded, size: 18),
                label: Text(
                  sync.isBusy ? l10n.cloudSyncSyncing : l10n.cloudSyncSyncNow,
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: FlightyColors.accent,
                  foregroundColor: FlightyColors.canvas,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  textStyle: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 10),

              // Secondary actions: Sign Out & Clear Cloud Backup
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: (sync.isBusy ||
                              (!sync.isEnabled && !sync.isAuthenticated))
                          ? null
                          : _onSignOutAndDisable,
                      icon: const Icon(Icons.logout_rounded, size: 16),
                      label: Text(l10n.cloudSyncSignOut),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: FlightyColors.textSecondary,
                        side: const BorderSide(color: FlightyColors.border),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: sync.isBusy ? null : _onClearCloudBackup,
                      icon: const Icon(Icons.delete_outline_rounded, size: 16),
                      label: Text(l10n.cloudSyncClearBackup),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: FlightyColors.red,
                        side: BorderSide(
                          color: FlightyColors.red.withValues(alpha: 0.5),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Optional Web OAuth Client ID (expandable)
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => setState(() => _showAdvanced = !_showAdvanced),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        _showAdvanced
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        size: 18,
                        color: FlightyColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          kIsWeb
                              ? l10n.cloudSyncAdvancedWeb
                              : l10n.cloudSyncAdvancedOther,
                          style: const TextStyle(
                            fontSize: 12,
                            color: FlightyColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_showAdvanced) ...<Widget>[
                const SizedBox(height: 6),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _clientIdController,
                        style: const TextStyle(fontSize: 13),
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: l10n.cloudSyncClientIdLabel,
                          hintText: 'xxxx.apps.googleusercontent.com',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      onPressed: sync.isBusy ? null : _saveWebClientId,
                      child: Text(l10n.actionSave),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
              ],

              const SizedBox(height: 6),
              Text(
                l10n.cloudSyncFooterHint,
                style: const TextStyle(
                  fontSize: 11,
                  color: FlightyColors.textMuted,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  _StatusVisual _statusVisual(AppLocalizations l10n, CloudSyncState sync) {
    if (!sync.isEnabled) {
      return _StatusVisual(
        label: l10n.cloudSyncStatusDisabled,
        foreground: FlightyColors.textSecondary,
        background: FlightyColors.surfaceElevated,
      );
    }
    switch (sync.status.state) {
      case SyncState.authenticating:
        return _StatusVisual(
          label: l10n.cloudSyncStatusSigningIn,
          foreground: FlightyColors.accent,
          background: FlightyColors.accentContainer,
        );
      case SyncState.syncing:
        return _StatusVisual(
          label: l10n.cloudSyncStatusSyncing,
          foreground: FlightyColors.accent,
          background: FlightyColors.accentContainer,
        );
      case SyncState.synced:
        return _StatusVisual(
          label: l10n.cloudSyncStatusSynced,
          foreground: FlightyColors.green,
          background: FlightyColors.greenContainer,
        );
      case SyncState.offline:
        return _StatusVisual(
          label: l10n.cloudSyncStatusOffline,
          foreground: FlightyColors.amber,
          background: FlightyColors.amberContainer,
        );
      case SyncState.conflict:
        return _StatusVisual(
          label: l10n.cloudSyncStatusConflict,
          foreground: FlightyColors.amber,
          background: FlightyColors.amberContainer,
        );
      case SyncState.error:
        return _StatusVisual(
          label: l10n.cloudSyncStatusError,
          foreground: FlightyColors.red,
          background: FlightyColors.redContainer,
        );
      case SyncState.idle:
        return _StatusVisual(
          label: l10n.cloudSyncStatusEnabled,
          foreground: FlightyColors.green,
          background: FlightyColors.greenContainer,
        );
    }
  }
}

class _StatusVisual {
  const _StatusVisual({
    required this.label,
    required this.foreground,
    required this.background,
  });

  final String label;
  final Color foreground;
  final Color background;
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Text(label, style: FlightyTextStyles.monoCaption),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: FlightyColors.textPrimary,
              fontFeatures: FlightyTextStyles.tabularFeatures,
            ),
          ),
        ),
      ],
    );
  }
}
