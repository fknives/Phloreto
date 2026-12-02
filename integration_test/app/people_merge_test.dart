import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:phloreto/features/faces/new_person_page.dart';
import 'package:phloreto/features/faces/reassign_page.dart';
import 'package:phloreto/features/merge/merge_page.dart';
import 'package:phloreto/features/people/people_page.dart';
import 'package:phloreto/features/person/person_page.dart';
import 'package:phloreto/features/picker/picker_page.dart';
import 'package:phloreto/features/photos/photos_page.dart';
import 'package:phloreto/features/shared/person_picker_row.dart';
import 'package:phloreto/features/viewer/viewer_page.dart';
import 'package:phloreto/features/viewer/widgets/viewer_face_row.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import 'support.dart';

const String _suite = 'people_merge';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() => clearE2eScreenshots(_suite));

  group('people', () {
    testWidgets('Given a synced library When two people are renamed Then their names are shown', (tester) async {
      useDesktopViewport(tester);
      e2eLog('rename test: preparing a synced fixture library');
      await openSyncedFixtureLibrary(tester);

      await _renameFirstTwoPeople(tester);
      await captureE2eScreenshot(tester, suite: _suite, step: '01-people-renamed');
    });

    testWidgets('Given two named people When one is merged into the other Then the source disappears', (tester) async {
      useDesktopViewport(tester);
      e2eLog('merge test: preparing a synced fixture library');
      await openSyncedFixtureLibrary(tester);
      await _renameFirstTwoPeople(tester);
      await captureE2eScreenshot(tester, suite: _suite, step: '01-people-renamed');

      await _openPerson(tester, 'Alice');
      await captureE2eScreenshot(tester, suite: _suite, step: '02-alice');
      e2eLog('merge test: opening the merge screen');
      await tester.tap(find.text('Merge…'));
      await tester.pumpAndSettle();
      await captureE2eScreenshot(tester, suite: _suite, step: '03-alice-merge');
      expect(find.byType(MergePage), findsOneWidget);

      await tester.tap(find.ancestor(of: find.text('Bob'), matching: find.byType(PersonPickerRow)));
      await tester.pump();
      expect(find.text('Merge 1 into Alice'), findsOneWidget);
      await captureE2eScreenshot(tester, suite: _suite, step: '04-merge-selection');

      await _mergeIntoAlice(tester);
      expect(find.byType(PersonPage), findsOneWidget);
      expect(find.text('Alice'), findsWidgets);
      await captureE2eScreenshot(tester, suite: _suite, step: '05-after-merge');

      await tapBack(tester, find.byType(PersonPage));
      expect(find.byType(PeoplePage), findsOneWidget);
      expect(find.text('${expectedFixturePeople - 1} people'), findsOneWidget);
      expect(find.byType(AppPersonCard), findsNWidgets(expectedFixturePeople - 1));
      expect(find.text('Alice'), findsWidgets);
      expect(find.text('Bob'), findsNothing);
      await captureE2eScreenshot(tester, suite: _suite, step: '06-people-after-merge');

      await goToTab(tester, 'Photos');
      expectProcessedPhotos();
      await captureE2eScreenshot(tester, suite: _suite, step: '07-photos-after-merge');
    });

    testWidgets('Given an assigned face When a new person is created Then the new person appears', (tester) async {
      useDesktopViewport(tester);
      e2eLog('new person test: preparing a synced fixture library');
      await openSyncedFixtureLibrary(tester);
      expectProcessedPhotos();
      await captureE2eScreenshot(tester, suite: _suite, step: '01-photos');

      final imageTile = find.byKey(ValueKey(fixtureImageNames.first));
      await tester.ensureVisible(imageTile);
      await tester.pumpAndSettle();
      await tester.tap(imageTile);
      await tester.pumpAndSettle();
      expect(find.byType(ViewerPage), findsOneWidget);
      await captureE2eScreenshot(tester, suite: _suite, step: '02-library-viewer');

      e2eLog('new person test: opening viewer details');
      await tester.tap(find.byTooltip('Show details'));
      await tester.pumpAndSettle();
      expect(find.byType(ViewerFaceRow), findsWidgets);
      await captureE2eScreenshot(tester, suite: _suite, step: '03-viewer-details');

      e2eLog('new person test: opening face actions');
      await tester.tap(find.byTooltip('Face actions').first);
      await tester.pumpAndSettle();
      await captureE2eScreenshot(tester, suite: _suite, step: '04-face-actions');

      await tester.tap(find.text('Reassign face…'));
      await tester.pumpAndSettle();
      expect(find.byType(ReassignPage), findsOneWidget);
      await captureE2eScreenshot(tester, suite: _suite, step: '05-reassign-page');

      await tester.tap(find.text('Create a new person…'));
      await tester.pumpAndSettle();
      expect(find.byType(NewPersonPage), findsOneWidget);
      await captureE2eScreenshot(tester, suite: _suite, step: '06-new-person-form');

      await _createCarol(tester);
      expect(find.byType(PersonPage), findsOneWidget);
      expect(find.text('Carol'), findsWidgets);
      await captureE2eScreenshot(tester, suite: _suite, step: '07-carol-created');

      await tapBack(tester, find.byType(PersonPage));
      expect(find.byType(ViewerPage), findsOneWidget);
      await captureE2eScreenshot(tester, suite: _suite, step: '08-back-to-viewer');

      await tapBack(tester, find.byType(ViewerPage));
      expect(find.byType(PhotosPage), findsOneWidget);
      expectProcessedPhotos();
      await captureE2eScreenshot(tester, suite: _suite, step: '09-photos-faces-unchanged');

      await goToTab(tester, 'People');
      expect(find.byType(PeoplePage), findsOneWidget);
      expect(find.text('${expectedFixturePeople + 1} people'), findsOneWidget);
      expect(find.byType(AppPersonCard), findsNWidgets(expectedFixturePeople + 1));
      expect(find.text('Carol'), findsWidgets);
      await captureE2eScreenshot(tester, suite: _suite, step: '10-people-with-carol');
    });

    testWidgets('Given a named person When pinned Then the pin survives close and reopen', (tester) async {
      useDesktopViewport(tester);
      e2eLog('pin test: preparing a synced fixture library');
      final folder = await openSyncedFixtureLibrary(tester);

      await goToTab(tester, 'People');
      await tester.tap(find.byType(AppPersonCard).first);
      await tester.pumpAndSettle();
      await _renamePerson(tester, 'Alice');
      expect(find.textContaining('pinned'), findsWidgets);
      await captureE2eScreenshot(tester, suite: _suite, step: '01-alice-renamed');

      e2eLog('pin test: unpinning Alice');
      await tester.tap(find.byTooltip(_unpinTooltip));
      await waitForUiGone(tester, find.textContaining('pinned'));
      await tester.pumpAndSettle();
      await captureE2eScreenshot(tester, suite: _suite, step: '02-alice-unpinned');

      e2eLog('pin test: pinning Alice again');
      await tester.tap(find.byTooltip(_pinTooltip));
      await waitForUi(tester, find.textContaining('pinned'));
      await tester.pumpAndSettle();
      await captureE2eScreenshot(tester, suite: _suite, step: '03-alice-pinned');

      await tapBack(tester, find.byType(PersonPage));
      expect(find.byType(PeoplePage), findsOneWidget);
      await captureE2eScreenshot(tester, suite: _suite, step: '04-people-after-pin');

      await goToSync(tester);
      await captureE2eScreenshot(tester, suite: _suite, step: '05-sync-before-close');

      await closeFolderAndWait(tester);
      expect(find.byType(PickerPage), findsOneWidget);
      await captureE2eScreenshot(tester, suite: _suite, step: '06-picker-after-close');

      await reopenLibrary(tester, folder.path);
      await goToTab(tester, 'People');
      await _openPerson(tester, 'Alice');
      expect(find.text('Alice'), findsWidgets);
      expect(find.textContaining('pinned'), findsWidgets);
      await captureE2eScreenshot(tester, suite: _suite, step: '07-alice-after-reopen');
    });

    testWidgets('Given two named people When a face is reassigned Then it moves to the selected person', (
      tester,
    ) async {
      useDesktopViewport(tester);
      e2eLog('reassign test: preparing a synced fixture library');
      await openSyncedFixtureLibrary(tester);
      await _renameFirstTwoPeople(tester);

      await _openPerson(tester, 'Bob');
      await captureE2eScreenshot(tester, suite: _suite, step: '01-bob');
      await tester.tap(find.byType(AppGalleryTile).first);
      await tester.pumpAndSettle();
      expect(find.byType(ViewerPage), findsOneWidget);

      await tester.tap(find.byTooltip('Show details'));
      await tester.pumpAndSettle();
      await waitForUi(tester, find.byType(ViewerFaceRow), timeout: const Duration(seconds: 5));

      final bobFaces = find.descendant(of: find.byType(ViewerFaceRow), matching: find.text('Bob'));
      expect(bobFaces, findsWidgets);
      final bobRow = find.ancestor(of: bobFaces.first, matching: find.byType(ViewerFaceRow));
      final rowKey = tester.widget<ViewerFaceRow>(bobRow).key;
      expect(rowKey, isNotNull);

      await tester.tap(find.descendant(of: bobRow, matching: find.byTooltip('Face actions')));
      await tester.pumpAndSettle();
      await captureE2eScreenshot(tester, suite: _suite, step: '02-bob-face-actions');

      await tester.tap(find.text('Reassign face…'));
      await tester.pumpAndSettle();
      expect(find.byType(ReassignPage), findsOneWidget);
      await captureE2eScreenshot(tester, suite: _suite, step: '03-reassign-page');

      final aliceRow = find.ancestor(of: find.text('Alice'), matching: find.byType(PersonPickerRow));
      await tester.tap(aliceRow);
      await tester.pump();
      expect(find.text('Assign to Alice'), findsOneWidget);
      await captureE2eScreenshot(tester, suite: _suite, step: '04-assign-to-alice');

      await tester.tap(find.text('Assign to Alice'));
      await waitForUi(tester, find.text('Face assigned to Alice'));
      await tester.pumpAndSettle();
      await captureE2eScreenshot(tester, suite: _suite, step: '05-face-assigned');

      await tapBack(tester, find.byType(ReassignPage));
      expect(find.byType(ViewerPage), findsOneWidget);
      final movedRow = find.byKey(rowKey!);
      await waitForUi(tester, find.descendant(of: movedRow, matching: find.text('Alice')));
      expect(find.descendant(of: movedRow, matching: find.text('Bob')), findsNothing);
      await captureE2eScreenshot(tester, suite: _suite, step: '06-viewer-face-moved');
    });

    testWidgets('Given an assigned face When set as avatar Then that action becomes disabled for it', (tester) async {
      useDesktopViewport(tester);
      e2eLog('avatar test: preparing a synced fixture library');
      await openSyncedFixtureLibrary(tester);

      Key? avatarFaceKey;
      for (final image in fixtureImageNames) {
        avatarFaceKey = await _openImageAndFindAvatarCandidate(tester, image);
        if (avatarFaceKey != null) break;

        await tapBack(tester, find.byType(ViewerPage));
        expect(find.byType(PhotosPage), findsOneWidget);
      }
      expect(avatarFaceKey, isNotNull, reason: 'Expected a person with more than one detected face.');
      await captureE2eScreenshot(tester, suite: _suite, step: '01-avatar-menu');

      await tester.tap(find.text(_setAvatarLabel));
      await waitForUiGone(tester, find.text(_setAvatarLabel));
      await tester.pumpAndSettle();

      final avatarFace = find.byKey(avatarFaceKey!);
      await tester.tap(find.descendant(of: avatarFace, matching: find.byTooltip('Face actions')));
      await tester.pumpAndSettle();
      await _waitForAvatarDisabled(tester);
      await captureE2eScreenshot(tester, suite: _suite, step: '02-avatar-menu-disabled');

      await tester.tap(find.descendant(of: avatarFace, matching: find.byTooltip('Face actions')));
      await tester.pumpAndSettle();
      await tapBack(tester, find.byType(ViewerPage));
      expect(find.byType(PhotosPage), findsOneWidget);
      await captureE2eScreenshot(tester, suite: _suite, step: '03-photos-after-avatar');
    });
  });
}

const String _setAvatarLabel = 'Set as avatar';
const String _pinTooltip = 'Pin person — keep their name, avatar and faces when people are regrouped.';
const String _unpinTooltip = 'Unpin person — allow regrouping to rebuild them automatically.';

Future<void> _renamePerson(WidgetTester tester, String name) async {
  e2eLog('renaming person to $name');
  final nameField = find.descendant(of: find.byType(PersonPage), matching: find.byType(TextField));
  expect(nameField, findsOneWidget);

  await tester.enterText(nameField, name);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
  expect(find.text(name), findsWidgets);
  e2eLog('person renamed to $name');
}

Future<void> _openPerson(WidgetTester tester, String name) async {
  e2eLog('opening person $name');
  final card = find.ancestor(of: find.text(name), matching: find.byType(AppPersonCard));
  await waitForUi(tester, card, timeout: const Duration(seconds: 10));
  expect(card, findsOneWidget);
  await tester.tap(card);
  await tester.pumpAndSettle();
  expect(find.byType(PersonPage), findsOneWidget);
  e2eLog('person page opened for $name');
}

Future<Key?> _openImageAndFindAvatarCandidate(WidgetTester tester, String image) async {
  e2eLog('avatar test: scanning $image for a non-avatar face');
  final imageTile = find.byKey(ValueKey(image));
  await tester.ensureVisible(imageTile);
  await tester.pumpAndSettle();
  await tester.tap(imageTile);
  await tester.pumpAndSettle();
  expect(find.byType(ViewerPage), findsOneWidget);

  final showDetails = find.byTooltip('Show details');
  if (showDetails.evaluate().isNotEmpty) {
    await tester.tap(showDetails);
    await tester.pumpAndSettle();
  }
  await waitForUi(tester, find.byType(ViewerFaceRow), timeout: const Duration(seconds: 5));

  final rowCount = find.byType(ViewerFaceRow).evaluate().length;
  for (var index = 0; index < rowCount; index++) {
    final row = find.byType(ViewerFaceRow).at(index);
    final face = tester.widget<ViewerFaceRow>(row);
    if (!face.face.isAssigned) continue;

    await tester.tap(find.descendant(of: row, matching: find.byTooltip('Face actions')));
    await tester.pumpAndSettle();

    final setAvatar = find.widgetWithText(MenuItemButton, _setAvatarLabel);
    expect(setAvatar, findsOneWidget);
    if (tester.widget<MenuItemButton>(setAvatar).onPressed != null) {
      e2eLog('avatar test: found a non-avatar face');
      return face.key;
    }

    await tester.tap(find.descendant(of: row, matching: find.byTooltip('Face actions')));
    await tester.pumpAndSettle();
  }
  return null;
}

Future<void> _waitForAvatarDisabled(WidgetTester tester) async {
  e2eLog('avatar test: waiting for the Set as avatar action to become disabled');
  final setAvatar = find.widgetWithText(MenuItemButton, _setAvatarLabel);
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (DateTime.now().isBefore(deadline)) {
    await pumpUiWithRealDelay(tester);
    final matches = setAvatar.evaluate();
    if (matches.length == 1 && tester.widget<MenuItemButton>(setAvatar).onPressed == null) return;
  }
  fail('The Set as avatar action did not become disabled.');
}

Future<void> _renameFirstTwoPeople(WidgetTester tester) async {
  e2eLog('renaming the first two people');
  await goToTab(tester, 'People');
  expect(find.byType(AppPersonCard), findsNWidgets(expectedFixturePeople));

  await tester.tap(find.byType(AppPersonCard).first);
  await tester.pumpAndSettle();
  await _renamePerson(tester, 'Alice');
  await tapBack(tester, find.byType(PersonPage));

  await tester.tap(find.byType(AppPersonCard).at(1));
  await tester.pumpAndSettle();
  await _renamePerson(tester, 'Bob');
  await tapBack(tester, find.byType(PersonPage));

  expect(find.text('Alice'), findsWidgets);
  expect(find.text('Bob'), findsWidgets);
  e2eLog('two people renamed');
}

Future<void> _mergeIntoAlice(WidgetTester tester) async {
  e2eLog('merging Bob into Alice');
  await tester.tap(find.text('Merge 1 into Alice'));
  await tester.pump();

  await waitForUiGone(tester, find.byType(MergePage));
  await tester.pumpAndSettle();
  e2eLog('merge finished');
}

Future<void> _createCarol(WidgetTester tester) async {
  e2eLog('creating Carol from the selected face');
  final nameField = find.descendant(of: find.byType(NewPersonPage), matching: find.byType(TextField));
  expect(nameField, findsOneWidget);

  await tester.enterText(nameField, 'Carol');
  await tester.pump();
  await tester.tap(find.text('Create person'));
  await tester.pump();

  await waitForUiGone(tester, find.byType(NewPersonPage));
  await tester.pumpAndSettle();
  e2eLog('Carol created');
}
