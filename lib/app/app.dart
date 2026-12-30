import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/flights/screens/flights_dashboard_screen.dart';
import '../l10n/app_localizations.dart';
import 'l10n/locale_controller.dart';
import 'theme/flighty_theme.dart';
import 'theme/theme_controller.dart';

/// App-wide native iOS-style scroll physics (`BouncingScrollPhysics` with
/// `ScrollDecelerationRate.normal` ballistic inertia and soft edge spring)
/// across mobile touch, trackpad, stylus, and desktop mouse drag.
class FlightyScrollBehavior extends MaterialScrollBehavior {
  const FlightyScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const <PointerDeviceKind>{
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
        PointerDeviceKind.invertedStylus,
        PointerDeviceKind.unknown,
      };

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics(
      decelerationRate: ScrollDecelerationRate.normal,
    );
  }

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    // Native iOS bounce replaces Android's Material stretch/glow indicator.
    return child;
  }
}

/// Root Flight Tracker Flutter application widget with full multi-language
/// localization (English & Spanish) and Light / Dark / System theme support.
class FlightTrackerApp extends ConsumerWidget {
  const FlightTrackerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLanguage = ref.watch(localeControllerProvider);
    final appTheme = ref.watch(themeControllerProvider);

    return MaterialApp(
      onGenerateTitle: (BuildContext ctx) =>
          AppLocalizations.of(ctx)?.appTitle ?? 'Flight Tracker',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const FlightyScrollBehavior(),
      theme: FlightyTheme.light(),
      darkTheme: FlightyTheme.dark(),
      themeMode: appTheme.themeMode,
      locale: appLanguage.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (BuildContext ctx, Widget? child) {
        final brightness = Theme.of(ctx).brightness;
        FlightyColors.applyBrightness(brightness);
        // KeyedSubtree ensures every descendant (including widgets reading
        // FlightyColors/FlightyTextStyles) repaints cleanly on brightness flips.
        return KeyedSubtree(
          key: ValueKey<Brightness>(brightness),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const FlightsDashboardScreen(),
    );
  }
}
