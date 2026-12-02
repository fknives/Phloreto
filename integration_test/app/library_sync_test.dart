import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:phloreto/features/photos/photos_page.dart';

import 'support.dart';

const String _suite = 'library_sync';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() => clearE2eScreenshots(_suite));

  group('library open', () {
    testWidgets('Given the fixture folder When the library opens Then Photos lists every image as unprocessed', (
      tester,
    ) async {
      useDesktopViewport(tester);
      e2eLog('library open test: preparing fixture folder');
      final folder = await copyFixtureImages();
      registerFolderCleanup(tester, folder);

      await openRealLibrary(tester, folder.path);
      await captureE2eScreenshot(tester, suite: _suite, step: '01-photos-unprocessed');

      expect(find.byType(PhotosPage), findsOneWidget);
      expectUnprocessedPhotos();
    });
  });

  group('sync', () {
    testWidgets(
      'Given an unprocessed fixture library When synced Then every image is processed with the expected faces',
      (tester) async {
        useDesktopViewport(tester);
        e2eLog('sync test: preparing fixture folder');
        final folder = await copyFixtureImages();
        registerFolderCleanup(tester, folder);

        await openRealLibrary(tester, folder.path);
        await goToSync(tester);
        await configureFixtureGrouping(tester);
        await startSyncAndWait(tester, done: syncStatValue('faces', '$expectedFixtureFaceTotal'));

        await captureE2eScreenshot(tester, suite: _suite, step: '01-sync-complete');

        expect(find.textContaining('Complete ·'), findsOneWidget);
        expectFixtureStats();

        await tester.ensureVisible(syncStatCard('images'));
        await tester.pumpAndSettle();
        await captureE2eScreenshot(tester, suite: _suite, step: '02-sync-stats');

        await goToTab(tester, 'Photos');
        await captureE2eScreenshot(tester, suite: _suite, step: '03-photos-processed');

        expectProcessedPhotos();
      },
    );

    testWidgets('Given a synced library When synced again Then no image is rescanned and counts stay the same', (
      tester,
    ) async {
      useDesktopViewport(tester);
      e2eLog('resync test: preparing and syncing the fixture folder');
      final folder = await copyFixtureImages();
      registerFolderCleanup(tester, folder);

      await openRealLibrary(tester, folder.path);
      await goToSync(tester);
      await configureFixtureGrouping(tester);
      await startSyncAndWait(tester, done: syncStatValue('faces', '$expectedFixtureFaceTotal'));

      await tester.ensureVisible(syncStatCard('images'));
      await tester.pumpAndSettle();
      await captureE2eScreenshot(tester, suite: _suite, step: '01-first-sync-stats');
      expectFixtureStats();

      e2eLog('resync test: starting the second sync');
      await startSyncAndWait(
        tester,
        done: find.textContaining(RegExp(r'^Complete · Finished at \d{2}:\d{2} · 4 files$')),
      );
      await captureE2eScreenshot(tester, suite: _suite, step: '02-second-sync-complete');

      // No elapsed duration means the second run found nothing to scan.
      expect(find.textContaining(RegExp(r'^Complete · Finished at \d{2}:\d{2} · 4 files$')), findsOneWidget);
      expectFixtureStats();

      await tester.ensureVisible(syncStatCard('images'));
      await tester.pumpAndSettle();
      await captureE2eScreenshot(tester, suite: _suite, step: '03-second-sync-stats');

      await goToTab(tester, 'Photos');
      await captureE2eScreenshot(tester, suite: _suite, step: '04-photos-after-resync');
      expectProcessedPhotos();
    });

    testWidgets('Given a synced library When the database is deleted and resynced Then counts return', (tester) async {
      useDesktopViewport(tester);
      e2eLog('delete test: preparing a synced fixture library');
      await openSyncedFixtureLibrary(tester);
      await goToSync(tester);

      e2eLog('delete test: deleting the database');
      await deleteDatabaseAndWait(tester);
      await tester.ensureVisible(syncStatCard('images'));
      await tester.pumpAndSettle();
      await captureE2eScreenshot(tester, suite: _suite, step: '01-database-deleted');

      expect(find.textContaining('Database deleted.'), findsOneWidget);
      expectSyncStat('images', '${fixtureImageNames.length}');
      expectSyncStat('processed', '0');
      expectSyncStat('failed', '0');
      expectSyncStat('missing', '0');
      expectSyncStat('faces', '0');
      expectSyncStat('people', '0');

      await goToTab(tester, 'Photos');
      await captureE2eScreenshot(tester, suite: _suite, step: '02-photos-unprocessed');
      expectUnprocessedPhotos();

      e2eLog('delete test: resyncing the fixture folder');
      await goToSync(tester);
      await startSyncAndWait(tester, done: syncStatValue('faces', '$expectedFixtureFaceTotal'));

      await tester.ensureVisible(syncStatCard('images'));
      await tester.pumpAndSettle();
      await captureE2eScreenshot(tester, suite: _suite, step: '03-resync-stats');
      expectFixtureStats();

      await goToTab(tester, 'Photos');
      await captureE2eScreenshot(tester, suite: _suite, step: '04-photos-resynced');
      expectProcessedPhotos();
    });
  });
}
