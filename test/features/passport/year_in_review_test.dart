import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flight_tracker/app/app.dart';
import 'package:flight_tracker/core/utils/image_exporter.dart';
import 'package:flight_tracker/data/local/database/app_database.dart';
import 'package:flight_tracker/data/local/local_database_providers.dart';
import 'package:flight_tracker/features/flights/state/flights_controller.dart';
import 'package:flight_tracker/features/passport/year_in_review_sheet.dart';
import 'package:flight_tracker/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Year-in-Review banner collapses/expands and opens embossed Passport card',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 900);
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

      // Load demo flights so Year in Review banner appears
      await tester.tap(find.text('Try Sample Demo Flights (15-State Preview)'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('year_in_review_banner_expanded')),
        findsOneWidget,
      );
      expect(find.textContaining('View Year in Review'), findsOneWidget);

      // Collapse banner
      await tester.tap(
        find.byKey(const ValueKey<String>('year_in_review_collapse_btn')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('year_in_review_banner_collapsed')),
        findsOneWidget,
      );

      // Expand banner back
      await tester.tap(
        find.byKey(const ValueKey<String>('year_in_review_expand_btn')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('year_in_review_banner_expanded')),
        findsOneWidget,
      );

      // Tap banner to open YearInReviewSheet
      await tester.tap(find.textContaining('View Year in Review'));
      await tester.pumpAndSettle();

      expect(find.text('FLIGHT PASSPORT · YEAR IN REVIEW'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('year_in_review_export_png_btn')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'YearInReviewSheet renders valid PNG bytes via RepaintBoundary.toImage()',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(520, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      Uint8List? exportedBytes;
      String? exportedFilename;

      final container = ProviderContainer(
        overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);
      container.read(flightsControllerProvider.notifier).loadDemoFlights();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: YearInReviewSheet(
                onExportPngBytes: (Uint8List bytes, {required String filename}) async {
                  exportedBytes = bytes;
                  exportedFilename = filename;
                  return ImageExportResult(
                    success: true,
                    isWebDownload: true,
                    savedPathOrFilename: filename,
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Use runAsync because RenderRepaintBoundary.toImage() uses engine rasterizer
      await tester.runAsync(() async {
        await tester.tap(
          find.byKey(const ValueKey<String>('year_in_review_export_png_btn')),
        );
        // Allow async toImage + PNG encoding to finish
        for (var i = 0; i < 20 && exportedBytes == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
      });
      await tester.pumpAndSettle();

      expect(exportedBytes, isNotNull);
      expect(exportedBytes!.length, greaterThan(100));
      // Verify PNG magic header: 0x89 0x50 0x4E 0x47 (\x89PNG)
      expect(exportedBytes!.sublist(0, 4), equals(<int>[137, 80, 78, 71]));
      expect(exportedFilename, matches(RegExp(r'^flight_passport_\d{4}\.png$')));
      expect(find.textContaining('Downloaded'), findsOneWidget);
    },
  );
}
