import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/app/app.dart';
import 'package:phloreto/features/library/library_cubit.dart';
import 'package:phloreto/features/photos/photos_page.dart';
import 'package:phloreto/features/picker/picker_page.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:provider/provider.dart';

/// Prints a prefixed progress line from the integration suite.
void e2eLog(String message) => debugPrint('E2E: $message');

/// Root folder for screenshots captured by e2e tests.
const String e2eScreenshotsRoot = 'e2e_screenshots';

/// Identifies the test-only repaint boundary wrapped around the app.
const Key e2eScreenshotBoundaryKey = ValueKey('e2e-screenshot-boundary');

/// Grouping value applied through the Sync UI for the fixture folder.
const int testMinimumFaces = 1;

/// The four fixture images bundled under `assets/test/` for the e2e suite.
const List<String> fixtureImageNames = [
  'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
  'Fatal_Error_2020.jpg',
  'Fatal_Error_es_Beck_Zoli.jpg',
  'Rimocz_Zsola_Fatal_Error.jpg',
];

/// Real detections produced by the bundled YuNet model for the fixture folder.
const Map<String, int> expectedFixtureFaceCounts = {
  'A_Dal_2019_Fatal_Error_2019-02-16.jpg': 6,
  'Fatal_Error_2020.jpg': 6,
  'Fatal_Error_es_Beck_Zoli.jpg': 3,
  'Rimocz_Zsola_Fatal_Error.jpg': 1,
};

const int expectedFixtureFaceTotal = 16;

/// Automatic people produced with [testMinimumFaces] (`minFaces: 1`).
const int expectedFixturePeople = 8;

const Size desktopViewport = Size(1280, 800);

void useDesktopViewport(WidgetTester tester) {
  tester.view.physicalSize = desktopViewport;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Writes the bundled fixture images into a fresh temp folder.
///
/// The images are loaded through [rootBundle] because macOS integration tests run inside the app sandbox,
/// where the repository's `test/fixtures` path is not available.
Future<Directory> copyFixtureImages() async {
  final target = await Directory.systemTemp.createTemp('phloreto_e2e_');
  e2eLog('copying ${fixtureImageNames.length} fixture images to ${target.path}');
  for (final name in fixtureImageNames) {
    final data = await rootBundle.load('assets/test/$name');
    final file = File('${target.path}/$name');
    await file.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
  }
  e2eLog('fixture images copied');
  return target;
}

/// The app context below the root providers.
BuildContext appContext(WidgetTester tester) => tester.element(find.byType(MaterialApp));

/// Pumps the real app and opens [folderPath] through the real library cubit.
///
/// The native folder picker is not exercised: integration tests call
/// [LibraryCubit.open] directly with a prepared temp folder.
Future<LibraryCubit> openRealLibrary(WidgetTester tester, String folderPath) async {
  e2eLog('launching the app');
  await tester.pumpWidget(const RepaintBoundary(key: e2eScreenshotBoundaryKey, child: PhloretoApp()));
  await tester.pumpAndSettle();
  expect(find.byType(PickerPage), findsOneWidget);

  e2eLog('opening library folder: $folderPath');
  final library = appContext(tester).read<LibraryCubit>();
  await tester.runAsync(() => library.open(folderPath));

  e2eLog('waiting for Photos or an open-folder error');
  final photos = find.byType(PhotosPage);
  final failure = find.textContaining('Could not open this folder');
  final started = DateTime.now();
  final deadline = started.add(const Duration(seconds: 30));
  var nextReport = 5;

  while (DateTime.now().isBefore(deadline)) {
    await pumpUiWithRealDelay(tester);

    if (photos.evaluate().isNotEmpty) {
      await tester.pumpAndSettle();
      expect(find.byType(PickerPage), findsNothing);
      e2eLog('library opened after ${DateTime.now().difference(started).inSeconds}s');
      return library;
    }

    if (failure.evaluate().isNotEmpty) {
      _logVisibleText(tester);
      fail('The library did not open. The picker shows a "Could not open this folder" error.');
    }

    final elapsed = DateTime.now().difference(started).inSeconds;
    if (elapsed >= nextReport) {
      e2eLog('still waiting for library open (${elapsed}s/30s)');
      nextReport += 5;
    }
  }

  _logVisibleText(tester);
  fail('Timed out after 30s waiting for Photos after opening the library.');
}

void _logVisibleText(WidgetTester tester) {
  final text = [
    for (final element in find.byType(Text).evaluate())
      if (element.widget case Text(:final data?)) data,
  ];
  e2eLog('visible text: $text');
}

/// Closes the real library and disposes the app providers.
Future<void> closeRealLibrary(WidgetTester tester) async {
  if (find.byType(MaterialApp).evaluate().isEmpty) return;

  e2eLog('closing the library and disposing the app');
  final library = appContext(tester).read<LibraryCubit>();
  await tester.runAsync(library.closeLibrary);
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpAndSettle();
  e2eLog('app disposed');
}

/// Registers teardown for one test's temp folder.
void registerFolderCleanup(WidgetTester tester, Directory folder) {
  addTearDown(() async {
    await closeRealLibrary(tester);
    if (await folder.exists()) await folder.delete(recursive: true);
  });
}

/// Gives the platform a short real-time slice, then pumps one frame.
///
/// A tight `pump` loop can starve async work on macOS,
/// making a poll look frozen even though the app is still opening storage or running a scan.
Future<void> pumpUiWithRealDelay(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
  await tester.pump(const Duration(milliseconds: 100));
}

/// Polls the UI until [finder] finds something, or fails after [timeout].
Future<void> waitForUi(WidgetTester tester, Finder finder, {Duration timeout = const Duration(seconds: 5)}) async {
  final started = DateTime.now();
  final deadline = started.add(timeout);
  var nextReport = 5;
  e2eLog('waiting up to ${timeout.inSeconds}s for $finder');

  while (DateTime.now().isBefore(deadline)) {
    await pumpUiWithRealDelay(tester);
    if (finder.evaluate().isNotEmpty) {
      e2eLog('found after ${DateTime.now().difference(started).inSeconds}s: $finder');
      return;
    }

    final elapsed = DateTime.now().difference(started).inSeconds;
    if (elapsed >= nextReport) {
      e2eLog('still waiting (${elapsed}s/${timeout.inSeconds}s): $finder');
      nextReport += 5;
    }
  }
  fail('Timed out after ${timeout.inSeconds}s waiting for $finder');
}

/// Polls the UI until [finder] finds nothing, or fails after [timeout].
Future<void> waitForUiGone(WidgetTester tester, Finder finder, {Duration timeout = const Duration(seconds: 5)}) async {
  final started = DateTime.now();
  final deadline = started.add(timeout);
  var nextReport = 5;
  e2eLog('waiting up to ${timeout.inSeconds}s for $finder to disappear');

  while (DateTime.now().isBefore(deadline)) {
    await pumpUiWithRealDelay(tester);
    if (finder.evaluate().isEmpty) {
      e2eLog('disappeared after ${DateTime.now().difference(started).inSeconds}s: $finder');
      return;
    }

    final elapsed = DateTime.now().difference(started).inSeconds;
    if (elapsed >= nextReport) {
      e2eLog('still present (${elapsed}s/${timeout.inSeconds}s): $finder');
      nextReport += 5;
    }
  }
  fail('Timed out after ${timeout.inSeconds}s waiting for $finder to disappear');
}

/// Taps a rail item and waits for the page transition to settle.
Future<void> goToTab(WidgetTester tester, String label) async {
  e2eLog('navigating to the $label tab');
  await tester.tap(find.descendant(of: find.byType(AppRail), matching: find.text(label)));
  await tester.pumpAndSettle();
  e2eLog('$label tab shown');
}

/// Opens the Sync tab and waits until its content is ready.
Future<void> goToSync(WidgetTester tester) async {
  await goToTab(tester, 'Sync');
  await waitForUi(tester, find.text('Start sync'), timeout: const Duration(seconds: 30));
  e2eLog('Sync controls are ready');
}

/// Taps the Back button belonging to [page], ignoring back buttons on hidden routes.
Future<void> tapBack(WidgetTester tester, Finder page) async {
  final back = find.descendant(of: page, matching: find.byTooltip('Back'));
  expect(back, findsOneWidget);

  e2eLog('tapping Back');
  await tester.tap(back);
  await tester.pumpAndSettle();
  e2eLog('back navigation settled');
}

/// Changes `min faces` through the Sync configuration UI and applies it.
Future<void> configureFixtureGrouping(WidgetTester tester) async {
  e2eLog('configuring fixture grouping through the Sync UI');

  final minFacesField = find.widgetWithText(AppNumberField, 'min faces');
  expect(minFacesField, findsOneWidget);
  await tester.ensureVisible(minFacesField);
  await tester.pumpAndSettle();

  e2eLog('setting min faces to $testMinimumFaces');
  final input = find.descendant(of: minFacesField, matching: find.byType(TextField));
  await tester.enterText(input, '$testMinimumFaces');
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();

  final apply = find.text('Apply');
  await waitForUi(tester, apply, timeout: const Duration(seconds: 5));
  await tester.ensureVisible(apply);
  await tester.pumpAndSettle();
  e2eLog('applying grouping settings');
  await tester.tap(apply);
  await tester.pump();

  await waitForUi(
    tester,
    find.text('Grouping settings applied. People rebuilt.'),
    timeout: const Duration(seconds: 10),
  );
  await tester.pumpAndSettle();
  e2eLog('grouping settings applied');
}

/// Taps Start sync and polls the UI until [done] appears.
Future<void> startSyncAndWait(
  WidgetTester tester, {
  required Finder done,
  Duration timeout = const Duration(minutes: 5),
}) async {
  final startButton = find.text('Start sync');
  await tester.ensureVisible(startButton);
  await tester.pumpAndSettle();
  e2eLog('starting sync');
  await tester.tap(startButton);
  await tester.pump();

  await waitForUi(tester, done, timeout: timeout);
  await tester.pumpAndSettle();
  e2eLog('sync finished');
}

/// Deletes the database through the Sync page and waits for the UI notice.
Future<void> deleteDatabaseAndWait(WidgetTester tester) async {
  e2eLog('opening the delete database confirmation');
  final deleteButton = find.text('Delete database');
  await tester.ensureVisible(deleteButton);
  await tester.pumpAndSettle();
  await tester.tap(deleteButton);
  await tester.pump();

  expect(
    find.text('Delete the database and index? The folder stays selected; everything returns to “not processed”.'),
    findsOneWidget,
  );

  e2eLog('confirming database deletion');
  final confirmDelete = find.text('Delete');
  await tester.ensureVisible(confirmDelete);
  await tester.pumpAndSettle();
  await tester.tap(confirmDelete);
  await tester.pump();

  await waitForUi(tester, find.textContaining('Database deleted.'), timeout: const Duration(minutes: 2));
  await tester.pumpAndSettle();
  e2eLog('database deleted');
}

/// Closes the current library through the Sync page and waits for the picker.
Future<void> closeFolderAndWait(WidgetTester tester) async {
  e2eLog('closing the folder');
  final closeButton = find.text('Close folder');
  await tester.ensureVisible(closeButton);
  await tester.pumpAndSettle();
  await tester.tap(closeButton);
  await tester.pump();

  await waitForUi(tester, find.byType(PickerPage), timeout: const Duration(seconds: 30));
  await tester.pumpAndSettle();
  e2eLog('folder closed, picker shown');
}

/// Reopens a folder through the real library cubit.
Future<void> reopenLibrary(WidgetTester tester, String folderPath) async {
  e2eLog('reopening library folder: $folderPath');
  await tester.runAsync(() => appContext(tester).read<LibraryCubit>().open(folderPath));
  await tester.pumpAndSettle();
  e2eLog('library reopened');
}

/// Opens the fixture folder, configures it through the Sync UI, syncs it, and
/// returns to Photos.
Future<Directory> openSyncedFixtureLibrary(WidgetTester tester) async {
  e2eLog('preparing a synced fixture library');
  final folder = await copyFixtureImages();
  registerFolderCleanup(tester, folder);

  await openRealLibrary(tester, folder.path);
  await goToSync(tester);
  await configureFixtureGrouping(tester);
  await startSyncAndWait(tester, done: syncStatValue('faces', '$expectedFixtureFaceTotal'));
  await goToTab(tester, 'Photos');

  e2eLog('synced fixture library ready');
  return folder;
}

Finder syncStatCard(String label) => find.ancestor(of: find.text(label), matching: find.byType(AppStatCard));

Finder syncStatValue(String label, String value) =>
    find.descendant(of: syncStatCard(label), matching: find.text(value));

void expectSyncStat(String label, String value) => expect(syncStatValue(label, value), findsOneWidget);

void expectFixtureStats() {
  expectSyncStat('images', '${fixtureImageNames.length}');
  expectSyncStat('processed', '${fixtureImageNames.length}');
  expectSyncStat('failed', '0');
  expectSyncStat('missing', '0');
  expectSyncStat('faces', '$expectedFixtureFaceTotal');
  expectSyncStat('people', '$expectedFixturePeople');
}

void expectUnprocessedPhotos() {
  expect(find.text('${fixtureImageNames.length} files · ${fixtureImageNames.length} not processed'), findsOneWidget);
  for (final name in fixtureImageNames) {
    final tile = find.byKey(ValueKey(name));
    expect(tile, findsOneWidget);
    expect(find.descendant(of: tile, matching: find.text('not processed')), findsOneWidget);
  }
}

void expectProcessedPhotos() {
  expect(find.text('${fixtureImageNames.length} files · all processed'), findsOneWidget);
  for (final entry in expectedFixtureFaceCounts.entries) {
    final tile = find.byKey(ValueKey(entry.key));
    expect(tile, findsOneWidget);
    final label = entry.value == 1 ? '1 face' : '${entry.value} faces';
    expect(find.descendant(of: tile, matching: find.text(label)), findsOneWidget);
  }
}

/// Clears the screenshot folder for one suite before its tests run.
Future<void> clearE2eScreenshots(String suite) async {
  final folder = Directory('$e2eScreenshotsRoot/$suite');
  if (await folder.exists()) await folder.delete(recursive: true);
}

/// Captures the current app state into `e2e_screenshots/<suite>/<test>/<step>.png`.
///
/// These images are diagnostic artifacts.
/// Each test gets its own folder so step names cannot collide across tests.
Future<void> captureE2eScreenshot(WidgetTester tester, {required String suite, required String step}) async {
  final testFolder = _slug(tester.testDescription);
  final folder = Directory('$e2eScreenshotsRoot/$suite/$testFolder');
  await folder.create(recursive: true);

  e2eLog('capturing screenshot: $step');
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(e2eScreenshotBoundaryKey));
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    try {
      return await image.toByteData(format: ui.ImageByteFormat.png);
    } finally {
      image.dispose();
    }
  });
  if (bytes == null) fail('Could not capture e2e screenshot "$step".');

  final file = File('${folder.path}/$step.png');
  await file.writeAsBytes(bytes.buffer.asUint8List());
  debugPrint('E2E screenshot: ${file.absolute.path}');
}

String _slug(String value) {
  final slug = value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_+|_+$'), '');
  return slug.length <= 100 ? slug : slug.substring(0, 100);
}
