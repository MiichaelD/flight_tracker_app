import 'package:drift/native.dart';
import 'package:flight_tracker/app/app.dart';
import 'package:flight_tracker/data/local/database/app_database.dart';
import 'package:flight_tracker/data/local/local_database_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

ProviderScope _buildTestApp(WidgetTester tester) {
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  addTearDown(db.close);
  return ProviderScope(
    overrides: <Override>[
      appDatabaseProvider.overrideWithValue(db),
    ],
    child: const FlightTrackerApp(),
  );
}

void main() {
  testWidgets(
    'starts clean with zero baked personal data and loads demo flights on tap',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp(tester));
      await tester.pump();

      // Clean empty departure board onboarding (no personal flights baked in).
      expect(find.text('Load Your Flights'), findsOneWidget);
      expect(find.text('Import from Google Docs / Notes'), findsOneWidget);

      // Tap optional demo preview and verify FlightCard & 15-state engine appear.
      final demoBtn = find.text('Try Sample Demo Flights (15-State Preview)');
      await tester.ensureVisible(demoBtn);
      await tester.tap(demoBtn);
      await tester.pumpAndSettle();

      expect(find.text('SFO'), findsWidgets);
      expect(find.text('LHR'), findsWidgets);

      await tester.scrollUntilVisible(
        find.text('15-STATE SMART ENGINE'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('15-STATE SMART ENGINE'), findsOneWidget);
      expect(find.text('SFO'), findsWidgets);
      expect(find.text('LHR'), findsWidgets);
    },
  );

  testWidgets(
    'renders mobile split-screen bottom sheet cleanly without layout overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp(tester));
      await tester.pump();

      final demoBtn = find.text('Try Sample Demo Flights (15-State Preview)');
      await tester.ensureVisible(demoBtn);
      await tester.tap(demoBtn);
      await tester.pumpAndSettle();

      expect(find.text('SFO'), findsWidgets);
      expect(find.text('LHR'), findsWidgets);

      await tester.scrollUntilVisible(
        find.text('15-STATE SMART ENGINE'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('15-STATE SMART ENGINE'), findsOneWidget);
    },
  );

  testWidgets(
    'allows viewing details, editing comments, and deleting a flight',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp(tester));
      await tester.pump();

      await tester.tap(find.text('Try Sample Demo Flights (15-State Preview)'));
      await tester.pumpAndSettle();

      // Open FlightDetailEditSheet via the edit button on the hero FlightCard
      await tester.tap(find.byTooltip('Flight Details & Edit'));
      await tester.pumpAndSettle();

      expect(find.text('COMMENTS & NOTES'), findsOneWidget);

      // Enter a comment and save
      final commentField = find.byType(TextField).first;
      await tester.enterText(commentField, 'Window seat 12A, smooth flight!');
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      expect(find.text('Window seat 12A, smooth flight!'), findsWidgets);

      // Re-open detail sheet and delete the flight
      await tester.tap(find.byTooltip('Flight Details & Edit'));
      await tester.pumpAndSettle();

      final deleteBtn = find.text('Delete');
      await tester.ensureVisible(deleteBtn);
      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();

      // Confirm deletion in AlertDialog
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();

      expect(find.text('Flight deleted.'), findsOneWidget);
    },
  );
}
