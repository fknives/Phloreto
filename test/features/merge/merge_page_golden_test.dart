import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/merge/merge_page.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:provider/provider.dart';

import '../../support/golden_helpers.dart';
import '../../support/image_fakes.dart';
import '../../support/people_fakes.dart';
import '../../support/photos_fixtures.dart';

void main() {
  setUpAll(loadGoldenFonts);

  testWidgets('Given the merge page under the dark theme When rendered Then the scene is captured', (tester) async {
    await pumpGoldenApp(tester, _mergePage(), precache: _avatarPrecache());

    await expectLater(find.byType(MergePage), matchesGoldenFile('goldens/merge_dark.png'));
  });
}

Widget _mergePage() {
  return MultiProvider(
    providers: [
      Provider<PeopleRepository>.value(
        value: FakePeopleRepository(personResult: const Ok(_alice), people: const [_alice, _bob, _carol]),
      ),
      Provider<ImageResolver>.value(value: const FakeImageResolver()),
    ],
    child: const MergePage(personId: 1),
  );
}

List<ImageProvider> _avatarPrecache() {
  return [
    fixtureImage('Fatal_Error_2020.face1.jpg'),
    fixtureImage('Fatal_Error_2020.face2.jpg'),
    fixtureImage('Fatal_Error_2020.face3.jpg'),
    for (final name in ['Fatal_Error_2020.face1.jpg', 'Fatal_Error_2020.face2.jpg', 'Fatal_Error_2020.face3.jpg'])
      ResizeImage.resizeIfNeeded(366, null, fixtureImage(name)),
  ];
}

const _alice = PersonSummary(
  id: 1,
  name: 'Alice',
  isPinned: true,
  avatar: PersonAvatar(
    faceId: 1,
    relativePath: 'Fatal_Error_2020.face1.jpg',
    box: ImageBox(x1: 0, y1: 0, x2: 366, y2: 366),
    imageWidth: 366,
    imageHeight: 366,
  ),
);

const _bob = PersonSummary(
  id: 2,
  name: 'Bob',
  isPinned: false,
  avatar: PersonAvatar(
    faceId: 2,
    relativePath: 'Fatal_Error_2020.face2.jpg',
    box: ImageBox(x1: 0, y1: 0, x2: 366, y2: 366),
    imageWidth: 366,
    imageHeight: 366,
  ),
);

const _carol = PersonSummary(
  id: 3,
  name: 'Carol',
  isPinned: false,
  avatar: PersonAvatar(
    faceId: 3,
    relativePath: 'Fatal_Error_2020.face3.jpg',
    box: ImageBox(x1: 0, y1: 0, x2: 366, y2: 366),
    imageWidth: 366,
    imageHeight: 366,
  ),
);
