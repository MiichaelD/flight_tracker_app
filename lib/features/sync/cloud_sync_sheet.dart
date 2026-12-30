import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/theme/flighty_theme.dart';
import '../../domain/models/sync_models.dart';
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
      _showSnack('Google Drive sync disabled. Local flights kept on device.');
    }
  }

  Future<void> _onSyncNow() async {
    final outcome =
        await ref.read(syncControllerProvider.notifier).syncNow(interactive: true);
    if (!mounted) return;
    _showSnack(outcome.message);
  }

  Future<void> _onSignOutAndDisable() async {
    await ref
        .read(syncControllerProvider.notifier)
        .disableDriveSync(signOut: true);
    if (!mounted) return;
    _showSnack('Signed out of Google Drive and disabled sync.');
  }

  Future<void> _onClearCloudBackup() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: FlightyColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: FlightyColors.border),
          ),
          title: const Text('Clear Google Drive Backup?'),
          content: const Text(
            'This permanently deletes flighty_backup_v1.json from your hidden '
            'Google Drive appDataFolder and disables Drive sync.\n\n'
            'Your local flights on this device will NOT be deleted.',
            style: TextStyle(color: FlightyColors.textSecondary, height: 1.4),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: FlightyColors.red,
                foregroundColor: FlightyColors.textPrimary,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete Cloud Backup'),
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
          ? 'Cleared saved Web OAuth Client ID.'
          : 'Saved Web OAuth Client ID.',
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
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

    final statusVisual = _statusVisual(sync);
    final lastSyncedLabel = sync.status.lastSyncedAt == null
        ? 'Never'
        : DateFormat('MMM d, y · HH:mm')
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
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Google Drive Sync',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: FlightyColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Private appDataFolder · Opt-in backup',
                          style: TextStyle(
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
                      title: const Text(
                        'Enable Google Drive Sync',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: FlightyColors.textPrimary,
                        ),
                      ),
                      subtitle: const Text(
                        'Off by default. Syncs your flights via Drive\'s hidden '
                        'appDataFolder without accessing your regular Drive files.',
                        style: TextStyle(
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
                        title: const Text(
                          'Auto-Sync Local Changes',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: FlightyColors.textPrimary,
                          ),
                        ),
                        subtitle: const Text(
                          'Automatically merge & back up after adding, editing, '
                          'importing, or deleting flights.',
                          style: TextStyle(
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
                  child: const Row(
                    children: <Widget>[
                      Icon(
                        Icons.info_outline_rounded,
                        color: FlightyColors.amber,
                        size: 18,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Demo Mode is active. Sample flights are never uploaded to Google Drive.',
                          style: TextStyle(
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
                      label: 'ACCOUNT',
                      value: sync.signedInEmail ??
                          (sync.isAuthenticated
                              ? 'Connected'
                              : 'Not signed in'),
                    ),
                    const SizedBox(height: 8),
                    _InfoRow(
                      label: 'LAST SYNCED',
                      value: lastSyncedLabel,
                    ),
                    const SizedBox(height: 8),
                    _InfoRow(
                      label: 'LOCAL FLIGHTS',
                      value: dashboard.isDemoData
                          ? 'Demo Mode (paused)'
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
                label: Text(sync.isBusy ? 'Syncing…' : 'Sync Now'),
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
                      label: const Text('Sign Out'),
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
                      label: const Text('Clear Cloud Backup'),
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
                      Text(
                        kIsWeb
                            ? 'Web OAuth Client ID (required for browser sign-in)'
                            : 'Advanced: Web OAuth Client ID',
                        style: const TextStyle(
                          fontSize: 12,
                          color: FlightyColors.textMuted,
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
                        decoration: const InputDecoration(
                          isDense: true,
                          labelText: 'Google OAuth Web Client ID',
                          hintText: 'xxxx.apps.googleusercontent.com',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      onPressed: sync.isBusy ? null : _saveWebClientId,
                      child: const Text('Save'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
              ],

              const SizedBox(height: 6),
              const Text(
                'You can also inspect hidden app data size or delete it anytime '
                'at drive.google.com → Settings → Manage apps.',
                style: TextStyle(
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

  _StatusVisual _statusVisual(CloudSyncState sync) {
    if (!sync.isEnabled) {
      return const _StatusVisual(
        label: 'DISABLED',
        foreground: FlightyColors.textSecondary,
        background: FlightyColors.surfaceElevated,
      );
    }
    switch (sync.status.state) {
      case SyncState.authenticating:
        return const _StatusVisual(
          label: 'SIGNING IN',
          foreground: FlightyColors.accent,
          background: FlightyColors.accentContainer,
        );
      case SyncState.syncing:
        return const _StatusVisual(
          label: 'SYNCING',
          foreground: FlightyColors.accent,
          background: FlightyColors.accentContainer,
        );
      case SyncState.synced:
        return const _StatusVisual(
          label: 'SYNCED',
          foreground: FlightyColors.green,
          background: FlightyColors.greenContainer,
        );
      case SyncState.offline:
        return const _StatusVisual(
          label: 'OFFLINE',
          foreground: FlightyColors.amber,
          background: FlightyColors.amberContainer,
        );
      case SyncState.conflict:
        return const _StatusVisual(
          label: 'CONFLICT',
          foreground: FlightyColors.amber,
          background: FlightyColors.amberContainer,
        );
      case SyncState.error:
        return const _StatusVisual(
          label: 'ERROR',
          foreground: FlightyColors.red,
          background: FlightyColors.redContainer,
        );
      case SyncState.idle:
        return const _StatusVisual(
          label: 'ENABLED',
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
