import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/faces/new_person_page.dart';
import 'package:phloreto/features/faces/reassign_page.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:provider/provider.dart';

import '../../support/golden_helpers.dart';
import '../../support/image_fakes.dart';
import '../../support/library_fakes.dart';
import '../../support/people_fakes.dart';
import '../../support/photos_fixtures.dart';

void main() {
  setUpAll(loadGoldenFonts);

  group('new person page', () {
    testWidgets('Given the new-person page When rendered Then the scene is captured', (tester) async {
      await pumpGoldenApp(
        tester,
        _facesPage(const NewPersonPage(relativePath: fixtureFace1, faceId: 7)),
        precache: _facePrecache(),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();

      await expectLater(find.byType(NewPersonPage), matchesGoldenFile('goldens/new_person_dark.png'));
    });
  });

  group('reassign page', () {
    testWidgets('Given the reassign page When rendered Then the scene is captured', (tester) async {
      await pumpGoldenApp(
        tester,
        _facesPage(const ReassignPage(relativePath: fixtureFace1, faceId: 7)),
        precache: _facePrecache(),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();

      await expectLater(find.byType(ReassignPage), matchesGoldenFile('goldens/reassign_dark.png'));
    });
  });
}

Widget _facesPage(Widget page) {
  final library = FakeLibraryRepository(snapshot: _facesSnapshot);
  final people = FakePeopleRepository(person: _alice, peopleResult: const Ok([_alice, _bob]));
  final images = FakeImageRepository(faces: _faces);
  addTearDown(library.dispose);
  addTearDown(people.dispose);
  addTearDown(images.dispose);

  return MultiProvider(
    providers: [
      Provider<LibraryRepository>.value(value: library),
      Provider<PeopleRepository>.value(value: people),
      Provider<ImageRepository>.value(value: images),
      Provider<GetImageDetails>(create: (context) => GetImageDetails(library, people)),
      Provider<ImageResolver>.value(value: const FakeImageResolver()),
    ],
    child: Scaffold(body: page),
  );
}

List<ImageProvider> _facePrecache() {
  return [
    for (final width in [48, 56, 64, 96, 100, 220, 300, 326, 366, 512])
      ResizeImage.resizeIfNeeded(width, null, fixtureImage(fixtureFace1)),
    fixtureImage(fixtureFace1),
  ];
}

const _alice = PersonSummary(
  id: 1,
  name: 'Alice',
  isPinned: true,
  avatar: PersonAvatar(
    faceId: 7,
    relativePath: 'Fatal_Error_2020.face1.jpg',
    box: ImageBox(x1: 0, y1: 0, x2: 366, y2: 366),
    imageWidth: 366,
    imageHeight: 366,
  ),
);

const _bob = PersonSummary(id: 2, name: 'Bob', isPinned: false);

const _facesSnapshot = LibrarySnapshot(
  folderPath: 'test/fixtures',
  images: [
    LibraryImage(
      relativePath: fixtureFace1,
      name: fixtureFace1,
      subdirectory: '',
      sizeBytes: 1000,
      mtimeMs: 1,
      width: 366,
      height: 366,
      faceCount: 1,
      outcome: ImageProcessed(),
    ),
  ],
  unreadableDirectories: [],
  missingCount: 0,
  pendingScanPaths: [],
);

const _faces = [
  FaceDetails(
    id: 7,
    imageRelativePath: fixtureFace1,
    box: ImageBox(x1: 20, y1: 20, x2: 346, y2: 346),
    score: 0.99,
    person: _alice,
  ),
];
