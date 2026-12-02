import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/sync/scan_bloc.dart';
import 'package:phloreto/features/sync/sync_bloc/sync_bloc.dart';
import 'package:phloreto/features/sync/sync_page.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../support/library_fakes.dart';
import '../../support/photos_fixtures.dart';
import '../../support/sync_fakes.dart';

void main() {
  late FakeLibraryRepository library;
  late FakeSettingsRepository settings;
  late FakeScanService scanService;
  late SyncBloc sync;
  late ScanBloc scan;
  late Widget widgetUnderTest;

  Widget buildPage() {
    return MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: MultiBlocProvider(
          providers: [
            BlocProvider<ScanBloc>.value(value: scan),
            BlocProvider<SyncBloc>.value(value: sync),
          ],
          child: const SyncPageBody(),
        ),
      ),
    );
  }

  setUp(() {
    library = FakeLibraryRepository(snapshot: photosSnapshot);
    settings = FakeSettingsRepository(stats: _storage);
    scanService = FakeScanService();
    sync = SyncBloc(library, settings, scanService, initialState: _state());
    scan = ScanBloc(scanService)..add(const ScanWatchStarted());
    widgetUnderTest = buildPage();

    addTearDown(library.dispose);
    addTearDown(scanService.dispose);
    addTearDown(scan.close);
    addTearDown(sync.close);
  });

  group('content', () {
    testWidgets('Given a loaded sync When the body renders Then the library, config and storage summaries are shown', (
      tester,
    ) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.text('LIBRARY'), findsOneWidget);
      expect(find.text('CONFIGURATION'), findsOneWidget);
      expect(find.text('STORAGE'), findsOneWidget);
      expect(find.text('2,345'), findsOneWidget);
      expect(find.text('12.4 MB'), findsOneWidget);
      expect(find.text('WAL'), findsOneWidget);
      expect(find.text('1.0 MB'), findsOneWidget);
      expect(find.text('8.1 MB'), findsOneWidget);
    });

    testWidgets('Given a loaded sync When the body renders Then the close-folder action is shown', (tester) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.text('Close folder'), findsOneWidget);
    });

    testWidgets('Given a running sync When the body renders Then the face and people counts are blank', (tester) async {
      sync = SyncBloc(library, settings, scanService, initialState: _state(syncing: true));
      addTearDown(sync.close);
      widgetUnderTest = buildPage();

      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      AppStatCard cardFor(String label) =>
          tester.widget<AppStatCard>(find.ancestor(of: find.text(label), matching: find.byType(AppStatCard)));

      expect(cardFor(const En().statFaces).value, '');
      expect(cardFor(const En().statPeople).value, '');
      expect(cardFor(const En().statPeople).description, '');
      expect(find.text('2,345'), findsNothing);
      expect(find.text('87'), findsNothing);
    });
  });

  group('notices', () {
    testWidgets('Given a grouping notice When the body renders Then it is shown', (tester) async {
      sync = SyncBloc(library, settings, scanService, initialState: _state(notice: SyncNotice.groupingSettingsApplied));
      addTearDown(sync.close);
      widgetUnderTest = buildPage();
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.text('Grouping settings applied. People rebuilt.'), findsOneWidget);
    });

    testWidgets('Given an index-cleared notice When the body renders Then it is shown', (tester) async {
      sync = SyncBloc(library, settings, scanService, initialState: _state(notice: SyncNotice.vectorIndexCleared));
      addTearDown(sync.close);
      widgetUnderTest = buildPage();
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.text('Vector index cleared. It will rebuild on the next match.'), findsOneWidget);
    });

    testWidgets('Given a deleted notice When the body renders Then it is shown', (tester) async {
      sync = SyncBloc(library, settings, scanService, initialState: _state(notice: SyncNotice.databaseDeleted));
      addTearDown(sync.close);
      widgetUnderTest = buildPage();
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.text('Database deleted. Everything is unprocessed.'), findsOneWidget);
    });

    testWidgets('Given a failure notice When the body renders Then the failure message is shown', (tester) async {
      sync = SyncBloc(
        library,
        settings,
        scanService,
        initialState: _state().copyWith(failure: SettingsFailure(AppFailureReason.updateSettings)),
      );
      addTearDown(sync.close);
      widgetUnderTest = buildPage();
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.text(const En().failureMessage(AppFailureReason.updateSettings)), findsOneWidget);
    });
  });

  group('error', () {
    testWidgets('Given a stats failure When the body renders Then the error and retry are shown', (tester) async {
      sync = SyncBloc(
        library,
        settings,
        scanService,
        initialState: SyncState(
          snapshot: photosSnapshot,
          loading: false,
          failure: SettingsFailure(AppFailureReason.readStats),
        ),
      );
      addTearDown(sync.close);
      widgetUnderTest = buildPage();

      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.text('Could not read the library'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('Given a stats failure When retry is tapped Then the content reloads', (tester) async {
      sync = SyncBloc(
        library,
        settings,
        scanService,
        initialState: SyncState(
          snapshot: photosSnapshot,
          loading: false,
          failure: SettingsFailure(AppFailureReason.readStats),
        ),
      );
      addTearDown(sync.close);
      widgetUnderTest = buildPage();
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(settings.statsCalls, 1);
      expect(find.text('LIBRARY'), findsOneWidget);
      expect(find.text('2,345'), findsOneWidget);
    });
  });

  group('configuration', () {
    testWidgets('Given a dirty detection draft When applied Then the draft is saved and rebuilt', (tester) async {
      settings.applyChange = SettingsChange.detection;
      sync = SyncBloc(
        library,
        settings,
        scanService,
        initialState: _state(draft: RecognitionConfig.defaults.copyWith(minScore: 0.8)),
      );
      addTearDown(sync.close);
      widgetUnderTest = buildPage();
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.textContaining('Detection settings changed'), findsOneWidget);
      await tester.ensureVisible(find.text('Apply & rebuild'));
      await tester.tap(find.text('Apply & rebuild'));
      await tester.pumpAndSettle();

      expect(sync.state.applying, isFalse);
      expect(sync.state.config.minScore, 0.8);
      expect(sync.state.isDirty, isFalse);
      expect(settings.resetCalls, 1);
      expect(scanService.startCalls, 1);
    });

    testWidgets('Given a dirty draft When discarded Then the config resets', (tester) async {
      sync = SyncBloc(
        library,
        settings,
        scanService,
        initialState: _state(draft: RecognitionConfig.defaults.copyWith(minScore: 0.8)),
      );
      addTearDown(sync.close);
      widgetUnderTest = buildPage();
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Discard'));
      await tester.tap(find.text('Discard'));
      await tester.pump();

      expect(sync.state.draft, RecognitionConfig.defaults);
      expect(sync.state.isDirty, isFalse);
    });

    testWidgets('Given a loaded sync When configuration values change Then the draft follows them', (tester) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(4));

      await tester.enterText(fields.at(1), '0.5');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(sync.state.draft.nmsThreshold, 0.5);

      await tester.enterText(fields.at(3), '20');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(sync.state.draft.minFaces, 20);

      await tester.ensureVisible(find.text('Reset to recommended'));
      await tester.tap(find.text('Reset to recommended'));
      await tester.pump();
      expect(sync.state.draft, RecognitionConfig.defaults);
    });
  });

  group('delete', () {
    testWidgets('Given a delete request When the body renders Then it asks for confirmation', (tester) async {
      sync = SyncBloc(library, settings, scanService, initialState: _state(confirmDelete: true));
      addTearDown(sync.close);
      widgetUnderTest = buildPage();
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.textContaining('Delete the database and index?'), findsOneWidget);
      await tester.ensureVisible(find.text('Cancel'));
      await tester.tap(find.text('Cancel'));
      await tester.pump();

      expect(sync.state.confirmDelete, isFalse);
    });
  });

  group('scan', () {
    testWidgets('Given a completed scan When the body renders Then the finished time and duration are shown', (
      tester,
    ) async {
      final completed = ScanBloc(
        scanService,
        initialState: ScanState(
          progress: const ScanProgress(
            phase: ScanPhase.completed,
            total: 1234,
            processed: 1234,
            elapsed: Duration(minutes: 4, seconds: 12),
          ),
          finishedAt: DateTime(2026, 11, 20, 14, 32),
        ),
      );
      addTearDown(completed.close);
      scan = completed;
      widgetUnderTest = buildPage();

      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.text('Complete · Finished at 14:32 · 1,234 files · 4m 12s'), findsOneWidget);
    });

    testWidgets('Given a running scan When the body renders Then progress and the current file are shown', (
      tester,
    ) async {
      scan = ScanBloc(
        scanService,
        initialState: const ScanState(
          progress: ScanProgress(phase: ScanPhase.running, total: 100, processed: 38, currentFile: 'IMG_1042.jpg'),
        ),
      );
      addTearDown(scan.close);
      widgetUnderTest = buildPage();

      await tester.pumpWidget(widgetUnderTest);
      await tester.pump();

      expect(find.text('38 / 100 · 38%'), findsOneWidget);
      expect(find.textContaining('current file: IMG_1042.jpg'), findsOneWidget);
      expect(find.text('Stop'), findsOneWidget);
    });

    testWidgets('Given a running scan When the body renders Then close folder stays enabled', (tester) async {
      scan = ScanBloc(
        scanService,
        initialState: const ScanState(
          progress: ScanProgress(phase: ScanPhase.running, total: 100, processed: 38, currentFile: 'IMG_1042.jpg'),
        ),
      );
      addTearDown(scan.close);
      widgetUnderTest = buildPage();

      await tester.pumpWidget(widgetUnderTest);
      await tester.pump();

      final close = tester.widget<AppButton>(find.widgetWithText(AppButton, 'Close folder'));
      expect(close.onPressed, isNotNull);
    });
  });

  group('controls', () {
    testWidgets('Given a loaded sync When Start sync is tapped Then the scan starts', (tester) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Start sync'));
      await tester.tap(find.text('Start sync'));
      await tester.pump();

      expect(scanService.startCalls, 1);
    });

    testWidgets('Given a loaded sync When Invalidate index is tapped Then the index is invalidated', (tester) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Invalidate index'));
      await tester.tap(find.text('Invalidate index'));
      await tester.pumpAndSettle();

      expect(settings.invalidateCalls, 1);
    });

    testWidgets('Given a loaded sync When Delete database is tapped Then confirmation is shown', (tester) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(sync.state.busy, isFalse);
      await tester.ensureVisible(find.text('Delete database'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(AppButton, 'Delete database'));
      await tester.pump();

      expect(sync.state.confirmDelete, isTrue);
    });

    testWidgets('Given a loaded sync When Close folder is tapped Then the scan stops and the library closes', (
      tester,
    ) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(sync.state.busy, isFalse);
      await tester.ensureVisible(find.text('Close folder'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(AppButton, 'Close folder'));
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump();

      expect(scanService.cancelAndWaitCalls, 1);
      expect(library.closeCalls, 1);
    });

    testWidgets('Given a cancelled scan When the body renders Then the stopped label is shown', (tester) async {
      scan = ScanBloc(
        scanService,
        initialState: const ScanState(progress: ScanProgress(phase: ScanPhase.cancelled)),
      );
      addTearDown(scan.close);
      widgetUnderTest = buildPage();
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.text('Stopped'), findsOneWidget);
    });
  });

  group('layout', () {
    testWidgets('Given a compact viewport When the body renders Then the compact layout is shown', (tester) async {
      tester.view.physicalSize = const Size(720, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.text('min score'), findsOneWidget);
      expect(find.text('Delete database'), findsOneWidget);
    });
  });
}

SyncState _state({RecognitionConfig? draft, bool confirmDelete = false, bool syncing = false, SyncNotice? notice}) {
  return SyncState(
    snapshot: photosSnapshot,
    storage: _storage,
    config: RecognitionConfig.defaults,
    draft: draft ?? RecognitionConfig.defaults,
    loading: false,
    confirmDelete: confirmDelete,
    syncing: syncing,
    notice: notice,
  );
}

const _storage = StorageSummary(
  faceCount: 2345,
  personCount: 87,
  namedPersonCount: 6,
  databaseBytes: 13002342,
  walBytes: 1048576,
  indexBytes: 8493466,
);
