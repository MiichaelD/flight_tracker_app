import 'package:drift/native.dart';
import 'package:flight_tracker/app/app.dart';
import 'package:flight_tracker/app/l10n/locale_controller.dart';
import 'package:flight_tracker/data/local/database/app_database.dart';
import 'package:flight_tracker/data/local/local_database_providers.dart';
import 'package:flight_tracker/domain/models/operational_status.dart';
import 'package:flight_tracker/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('LocaleController defaults to system and persists EN/ES selection across restarts', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    // Session 1: default is System, switch to Spanish
    final s1 = ProviderContainer(
      overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
    );
    await s1.read(localeControllerProvider.notifier).whenHydrated;
    expect(s1.read(localeControllerProvider), AppLanguage.system);

    await s1.read(localeControllerProvider.notifier).setLanguage(AppLanguage.es);
    expect(s1.read(localeControllerProvider), AppLanguage.es);
    s1.dispose();

    // Session 2: fresh app start hydrates Spanish
    final s2 = ProviderContainer(
      overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
    );
    await s2.read(localeControllerProvider.notifier).whenHydrated;
    expect(s2.read(localeControllerProvider), AppLanguage.es);

    // Switch back to English and verify persistence
    await s2.read(localeControllerProvider.notifier).setLanguage(AppLanguage.en);
    s2.dispose();

    final s3 = ProviderContainer(
      overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(s3.dispose);
    await s3.read(localeControllerProvider.notifier).whenHydrated;
    expect(s3.read(localeControllerProvider), AppLanguage.en);
  });

  test('All 15 FlightPhase display labels localize cleanly in English and Spanish', () async {
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    final es = await AppLocalizations.delegate.load(const Locale('es'));

    for (final phase in FlightPhase.values) {
      final enLabel = localizedPhaseName(en, phase);
      final esLabel = localizedPhaseName(es, phase);
      expect(enLabel, isNotEmpty);
      expect(esLabel, isNotEmpty);
    }
    expect(en.appTitle, 'Flight Tracker');
    expect(es.appTitle, 'Rastreador de Vuelos');
  });

  testWidgets('FlightTrackerApp switches dynamically between English and Spanish via LanguagePickerSheet', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
        child: const FlightTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Default English
    expect(find.text('Flight Tracker'), findsOneWidget);
    expect(find.text('Load Your Flights'), findsOneWidget);

    // Open language picker and switch to Spanish
    await tester.tap(find.byTooltip('Change Language'));
    await tester.pumpAndSettle();

    expect(find.text('Español'), findsOneWidget);
    await tester.tap(find.text('Español'));
    await tester.pumpAndSettle();

    // Dashboard updates immediately to Spanish
    expect(find.text('Rastreador de Vuelos'), findsOneWidget);
    expect(find.text('Carga tus vuelos'), findsOneWidget);
    expect(find.text('TABLERO DE SALIDAS LISTO'), findsOneWidget);

    // Switch back to English via Spanish tooltip
    await tester.tap(find.byTooltip('Cambiar idioma'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.text('Flight Tracker'), findsOneWidget);
    expect(find.text('Load Your Flights'), findsOneWidget);
  });
}
