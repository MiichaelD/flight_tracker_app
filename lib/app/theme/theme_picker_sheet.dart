import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/locale_controller.dart';
import 'flighty_theme.dart';
import 'theme_controller.dart';

/// Bottom sheet allowing the user to pick the app theme (System Default,
/// Light, or Dark) — persisted automatically in Drift `sync_metadata`.
class ThemePickerSheet extends ConsumerWidget {
  const ThemePickerSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final selected = ref.watch(themeControllerProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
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
            Row(
              children: <Widget>[
                Icon(
                  Icons.palette_outlined,
                  color: FlightyColors.accent,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Text(
                  l10n.themeTitle,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: FlightyColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Material(
              color: FlightyColors.surfaceElevated,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: FlightyColors.border),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _ThemeOptionTile(
                    icon: Icons.brightness_auto_rounded,
                    title: l10n.themeSystem,
                    subtitle: l10n.themeSystemSubtitle,
                    isSelected: selected == AppThemePreference.system,
                    onTap: () =>
                        _select(context, ref, AppThemePreference.system),
                  ),
                  const Divider(height: 1),
                  _ThemeOptionTile(
                    icon: Icons.light_mode_rounded,
                    title: l10n.themeLight,
                    subtitle: l10n.themeLightSubtitle,
                    isSelected: selected == AppThemePreference.light,
                    onTap: () =>
                        _select(context, ref, AppThemePreference.light),
                  ),
                  const Divider(height: 1),
                  _ThemeOptionTile(
                    icon: Icons.dark_mode_rounded,
                    title: l10n.themeDark,
                    subtitle: l10n.themeDarkSubtitle,
                    isSelected: selected == AppThemePreference.dark,
                    onTap: () => _select(context, ref, AppThemePreference.dark),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _select(
    BuildContext context,
    WidgetRef ref,
    AppThemePreference pref,
  ) async {
    await ref.read(themeControllerProvider.notifier).setTheme(pref);
    if (context.mounted) {
      Navigator.of(context).pop(pref);
    }
  }
}

class _ThemeOptionTile extends StatelessWidget {
  const _ThemeOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(
        icon,
        color: isSelected ? FlightyColors.accent : FlightyColors.textSecondary,
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: FlightyColors.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontSize: 12,
          color: FlightyColors.textSecondary,
        ),
      ),
      trailing: isSelected
          ? Icon(
              Icons.check_circle_rounded,
              color: FlightyColors.green,
            )
          : Icon(
              Icons.radio_button_unchecked_rounded,
              color: FlightyColors.textMuted,
              size: 20,
            ),
    );
  }
}
