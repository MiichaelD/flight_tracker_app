import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/flighty_theme.dart';
import 'locale_controller.dart';

/// Bottom sheet allowing the user to pick the app language (System Default,
/// English, Español, and any future locales added to [AppLanguage]).
class LanguagePickerSheet extends ConsumerWidget {
  const LanguagePickerSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final selected = ref.watch(localeControllerProvider);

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
                const Icon(
                  Icons.translate_rounded,
                  color: FlightyColors.accent,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Text(
                  l10n.language,
                  style: const TextStyle(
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
                side: const BorderSide(color: FlightyColors.border),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _LanguageOptionTile(
                    title: l10n.languageSystem,
                    subtitle: l10n.languageSystemSubtitle,
                    isSelected: selected == AppLanguage.system,
                    onTap: () => _select(context, ref, AppLanguage.system),
                  ),
                  const Divider(height: 1),
                  _LanguageOptionTile(
                    title: l10n.languageEnglish,
                    subtitle: 'EN',
                    isSelected: selected == AppLanguage.en,
                    onTap: () => _select(context, ref, AppLanguage.en),
                  ),
                  const Divider(height: 1),
                  _LanguageOptionTile(
                    title: l10n.languageSpanish,
                    subtitle: 'ES',
                    isSelected: selected == AppLanguage.es,
                    onTap: () => _select(context, ref, AppLanguage.es),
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
    AppLanguage lang,
  ) async {
    await ref.read(localeControllerProvider.notifier).setLanguage(lang);
    if (context.mounted) {
      Navigator.of(context).pop(lang);
    }
  }
}

class _LanguageOptionTile extends StatelessWidget {
  const _LanguageOptionTile({
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      title: Text(
        title,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: FlightyColors.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          fontSize: 12,
          color: FlightyColors.textSecondary,
        ),
      ),
      trailing: isSelected
          ? const Icon(
              Icons.check_circle_rounded,
              color: FlightyColors.green,
            )
          : const Icon(
              Icons.radio_button_unchecked_rounded,
              color: FlightyColors.textMuted,
              size: 20,
            ),
    );
  }
}
