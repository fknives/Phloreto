import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:phloreto/features/people/people_page.dart';
import 'package:phloreto/features/person/person_page.dart';
import 'package:phloreto/features/photos/photos_page.dart';
import 'package:phloreto/features/picker/picker_page.dart';
import 'package:phloreto/features/sync/sync_page.dart';
import 'package:phloreto/features/viewer/viewer_page.dart';
import 'package:phloreto/features/viewer/widgets/viewer_face_row.dart';
import 'package:phloreto/features/viewer/widgets/viewer_sidebar.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import 'support.dart';

const String _suite = 'navigation';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() => clearE2eScreenshots(_suite));

  group('navigation', () {
    testWidgets('Given a synced library When navigating the shell Then Photos, Sync, People and viewers open', (
      tester,
    ) async {
      useDesktopViewport(tester);
      e2eLog('navigation test: preparing a synced fixture library');
      await openSyncedFixtureLibrary(tester);

      expect(find.byType(PhotosPage), findsOneWidget);
      expectProcessedPhotos();
      await captureE2eScreenshot(tester, suite: _suite, step: '01-photos');

      final image = fixtureImageNames.first;
      e2eLog('navigation test: opening library viewer for $image');
      final imageTile = find.byKey(ValueKey(image));
      await tester.ensureVisible(imageTile);
      await tester.pumpAndSettle();
      await tester.tap(imageTile);
      await tester.pumpAndSettle();

      expect(find.byType(ViewerPage), findsOneWidget);
      expect(find.descendant(of: find.byType(AppTitleBar), matching: find.text(image)), findsOneWidget);

      e2eLog('navigation test: opening viewer details');
      await tester.tap(find.byTooltip('Show details'));
      await tester.pumpAndSettle();

      expect(find.byType(ViewerSidebar), findsOneWidget);
      expect(find.text('Faces'), findsOneWidget);
      expect(find.byType(ViewerFaceRow), findsNWidgets(expectedFixtureFaceCounts[image]!));
      await captureE2eScreenshot(tester, suite: _suite, step: '02-library-viewer-details');

      e2eLog('navigation test: going to the next image');
      await tester.tap(find.byTooltip('Next image'));
      await tester.pumpAndSettle();
      expect(find.byType(ViewerPage), findsOneWidget);
      expect(find.descendant(of: find.byType(AppTitleBar), matching: find.text(image)), findsNothing);
      await captureE2eScreenshot(tester, suite: _suite, step: '03-library-viewer-next');

      e2eLog('navigation test: going back to the previous image');
      await tester.tap(find.byTooltip('Previous image'));
      await tester.pumpAndSettle();
      expect(find.descendant(of: find.byType(AppTitleBar), matching: find.text(image)), findsOneWidget);
      await captureE2eScreenshot(tester, suite: _suite, step: '04-library-viewer-previous');

      await tapBack(tester, find.byType(ViewerPage));
      expect(find.byType(PhotosPage), findsOneWidget);
      await captureE2eScreenshot(tester, suite: _suite, step: '05-back-to-photos');

      await goToTab(tester, 'Sync');
      expect(find.byType(SyncPageBody), findsOneWidget);
      expect(find.text('Start sync'), findsOneWidget);
      expect(find.text('Close folder'), findsOneWidget);
      await captureE2eScreenshot(tester, suite: _suite, step: '06-sync-tab');

      await goToTab(tester, 'People');
      expect(find.byType(PeoplePage), findsOneWidget);
      expect(find.byType(AppPersonCard), findsNWidgets(expectedFixturePeople));
      await captureE2eScreenshot(tester, suite: _suite, step: '07-people');

      e2eLog('navigation test: opening the first person');
      await tester.tap(find.byType(AppPersonCard).first);
      await tester.pumpAndSettle();
      expect(find.byType(PersonPage), findsOneWidget);
      expect(find.byType(AppGalleryTile), findsWidgets);
      await captureE2eScreenshot(tester, suite: _suite, step: '08-person');

      e2eLog('navigation test: opening a person image viewer');
      await tester.tap(find.byType(AppGalleryTile).first);
      await tester.pumpAndSettle();
      expect(find.byType(ViewerPage), findsOneWidget);
      await captureE2eScreenshot(tester, suite: _suite, step: '09-person-viewer');

      await tapBack(tester, find.byType(ViewerPage));
      expect(find.byType(PersonPage), findsOneWidget);
      await captureE2eScreenshot(tester, suite: _suite, step: '10-back-to-person');

      await tapBack(tester, find.byType(PersonPage));
      expect(find.byType(PeoplePage), findsOneWidget);
      await captureE2eScreenshot(tester, suite: _suite, step: '11-back-to-people');
    });

    testWidgets('Given an open library When the folder is closed Then the picker returns and reopening keeps data', (
      tester,
    ) async {
      useDesktopViewport(tester);
      e2eLog('close/reopen test: preparing a synced fixture library');
      final folder = await openSyncedFixtureLibrary(tester);

      await goToSync(tester);
      await captureE2eScreenshot(tester, suite: _suite, step: '01-sync-before-close');

      await closeFolderAndWait(tester);
      expect(find.byType(PickerPage), findsOneWidget);
      expect(find.text('Welcome to Phloreto'), findsOneWidget);
      await captureE2eScreenshot(tester, suite: _suite, step: '02-picker-after-close');

      e2eLog('close/reopen test: reopening the library');
      await reopenLibrary(tester, folder.path);
      expect(find.byType(PhotosPage), findsOneWidget);
      expectProcessedPhotos();
      await captureE2eScreenshot(tester, suite: _suite, step: '03-photos-after-reopen');
    });
  });
}
