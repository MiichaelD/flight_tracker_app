import 'package:drift/native.dart';
import 'package:flight_tracker/app/app.dart';
import 'package:flight_tracker/app/theme/flighty_theme.dart';
import 'package:flight_tracker/app/theme/theme_controller.dart';
import 'package:flight_tracker/data/local/database/app_database.dart';
import 'package:flight_tracker/data/local/local_database_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ThemeController defaults to system and persists light/dark selection across restarts', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    // Boot 1: default is System, switch to Light
    final s1 = ProviderContainer(
      overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
    );
    await s1.read(themeControllerProvider.notifier).whenHydrated;
    expect(s1.read(themeControllerProvider), AppThemePreference.system);

    await s1
        .read(themeControllerProvider.notifier)
        .setTheme(AppThemePreference.light);
    expect(s1.read(themeControllerProvider), AppThemePreference.light);
    s1.dispose();

    // Boot 2: restores Light from Drift, then switches to Dark
    final s2 = ProviderContainer(
      overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
    );
    await s2.read(themeControllerProvider.notifier).whenHydrated;
    expect(s2.read(themeControllerProvider), AppThemePreference.light);

    await s2
        .read(themeControllerProvider.notifier)
        .setTheme(AppThemePreference.dark);
    s2.dispose();

    // Boot 3: restores Dark from Drift
    final s3 = ProviderContainer(
      overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(s3.dispose);
    await s3.read(themeControllerProvider.notifier).whenHydrated;
    expect(s3.read(themeControllerProvider), AppThemePreference.dark);
  });

  testWidgets('FlightTrackerApp switches dynamically between Light, Dark, and System via ThemePickerSheet', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() => FlightyColors.applyBrightness(Brightness.dark));

    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
        child: const FlightTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Open Theme Picker and switch to Light Mode
    await tester.tap(find.byTooltip('Change Theme'));
    await tester.pumpAndSettle();

    expect(find.text('Theme'), findsOneWidget);
    expect(find.text('System Default'), findsOneWidget);
    expect(find.text('Light'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();

    expect(FlightyColors.isDark, isFalse);
    expect(FlightyColors.surface, FlightyPalette.light.surface);

    // Switch to Dark Mode
    await tester.tap(find.byTooltip('Change Theme'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(FlightyColors.isDark, isTrue);
    expect(FlightyColors.surface, FlightyPalette.dark.surface);
  });
}
