import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/viewer/viewer_page.dart';
import 'package:phloreto/platform/reveal_path.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:provider/provider.dart';

import '../../support/golden_helpers.dart';
import '../../support/image_fakes.dart';
import '../../support/library_fakes.dart';
import '../../support/people_fakes.dart';
import '../../support/photos_fixtures.dart';
import '../../support/preferences_fakes.dart';

void main() {
  setUpAll(loadGoldenFonts);

  testWidgets('Given the viewer on a compact viewport When rendered Then the compact overlay is captured', (
    tester,
  ) async {
    await pumpGoldenApp(tester, const _ViewerStory(), size: const Size(720, 900), precache: _viewerPrecache());

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await gesture.moveTo(tester.getCenter(find.text('Alice')));
    await tester.pumpAndSettle();

    await expectLater(find.byType(ViewerPage), matchesGoldenFile('goldens/viewer_compact.png'));
  });

  testWidgets('Given the expanded viewport When rendered Then the expanded scene is captured', (tester) async {
    await pumpGoldenApp(tester, const _ViewerStory(), precache: _viewerPrecache());

    await expectLater(find.byType(ViewerPage), matchesGoldenFile('goldens/viewer_expanded.png'));
  });
}

List<ImageProvider> _viewerPrecache() {
  return [
    for (final width in [1200, 720, 300, 280, 240, 390])
      ResizeImage.resizeIfNeeded(width, null, fixtureImage('A_Dal_2019_Fatal_Error_2019-02-16.jpg')),
  ];
}

class _ViewerStory extends StatelessWidget {
  const _ViewerStory();

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<LibraryRepository>(
          create: (_) => FakeLibraryRepository(snapshot: photosSnapshot),
          dispose: (_, repository) => unawaited(repository.dispose()),
        ),
        Provider<RevealPathAction>.value(value: _noopReveal),
        Provider<PeopleRepository>.value(value: FakePeopleRepository()),
        Provider<ImageRepository>(
          create: (_) => FakeImageRepository(faces: _viewerFaces),
          dispose: (_, repository) => unawaited((repository as FakeImageRepository).dispose()),
        ),
        Provider<GetImageDetails>(create: (context) => GetImageDetails(context.read(), context.read())),
        Provider<PreferencesRepository>.value(value: FakePreferencesRepository(imageDetailsOpen: true)),
        Provider<ImageResolver>.value(value: const FakeImageResolver()),
      ],
      child: ViewerPage(relativePath: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg'),
    );
  }
}

const _viewerAlice = PersonSummary(
  id: 1,
  name: 'Alice',
  isPinned: true,
  avatar: PersonAvatar(
    faceId: 99,
    relativePath: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
    box: ImageBox(x1: 200, y1: 100, x2: 500, y2: 400),
    imageWidth: 1200,
    imageHeight: 800,
  ),
);

const _viewerBob = PersonSummary(
  id: 2,
  name: 'Bob',
  isPinned: false,
  avatar: PersonAvatar(
    faceId: 98,
    relativePath: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
    box: ImageBox(x1: 520, y1: 180, x2: 760, y2: 420),
    imageWidth: 1200,
    imageHeight: 800,
  ),
);

const _viewerFaces = [
  FaceDetails(
    id: 10,
    imageRelativePath: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
    box: ImageBox(x1: 200, y1: 100, x2: 500, y2: 400),
    score: 0.99,
    person: _viewerAlice,
  ),
  FaceDetails(
    id: 11,
    imageRelativePath: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
    box: ImageBox(x1: 440, y1: 160, x2: 720, y2: 640),
    score: 0.95,
    person: _viewerBob,
  ),
  FaceDetails(
    id: 12,
    imageRelativePath: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
    box: ImageBox(x1: 860, y1: 40, x2: 1140, y2: 430),
    score: 0.9,
  ),
];

Future<void> _noopReveal(String absolutePath) async {}
