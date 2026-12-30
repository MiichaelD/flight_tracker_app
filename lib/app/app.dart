import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/flights/screens/flights_dashboard_screen.dart';
import '../l10n/app_localizations.dart';
import 'l10n/locale_controller.dart';
import 'theme/flighty_theme.dart';

/// Root Flight Tracker Flutter application widget with full multi-language
/// localization support (English & Spanish; extensible via `lib/l10n/*.arb`).
class FlightTrackerApp extends ConsumerWidget {
  const FlightTrackerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLanguage = ref.watch(localeControllerProvider);

    return MaterialApp(
      onGenerateTitle: (BuildContext ctx) =>
          AppLocalizations.of(ctx)?.appTitle ?? 'Flight Tracker',
      debugShowCheckedModeBanner: false,
      theme: FlightyTheme.dark(),
      locale: appLanguage.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const FlightsDashboardScreen(),
    );
  }
}
