import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/person/person_page.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:provider/provider.dart';

import '../../support/golden_helpers.dart';
import '../../support/image_fakes.dart';
import '../../support/people_fakes.dart';
import '../../support/photos_fixtures.dart';

void main() {
  setUpAll(loadGoldenFonts);

  testWidgets('Given the person page under the dark theme When rendered Then the dark scene is captured', (
    tester,
  ) async {
    final router = _personRouter();
    addTearDown(router.dispose);

    await pumpGoldenApp(tester, const SizedBox(), router: router, precache: _personPrecache());

    await expectLater(find.byType(PersonPage), matchesGoldenFile('goldens/person_dark.png'));
  });

  testWidgets('Given the compact viewport When rendered Then the compact person scene is captured', (tester) async {
    final router = _personRouter();
    addTearDown(router.dispose);

    await pumpGoldenApp(
      tester,
      const SizedBox(),
      size: const Size(720, 900),
      router: router,
      precache: _personPrecache(),
    );

    await expectLater(find.byType(PersonPage), matchesGoldenFile('goldens/person_compact.png'));
  });
}

List<ImageProvider> _personPrecache() {
  return [
    for (final width in [100, 300, 512, 720, 768, 1080])
      for (final name in [
        'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
        'Fatal_Error_2020.jpg',
        'Fatal_Error_es_Beck_Zoli.jpg',
      ])
        ResizeImage.resizeIfNeeded(width, null, fixtureImage(name)),
  ];
}

GoRouter _personRouter() {
  return GoRouter(
    initialLocation: '/people/1',
    routes: [
      GoRoute(
        path: '/people/:personId',
        builder: (context, state) => MultiProvider(
          providers: [
            Provider<PeopleRepository>.value(
              value: FakePeopleRepository(person: _personAlice, personImages: photosSnapshot.images),
            ),
            Provider<ImageResolver>.value(value: const FakeImageResolver()),
          ],
          child: PersonPage(personId: int.parse(state.pathParameters['personId']!)),
        ),
      ),
      GoRoute(
        path: '/people',
        builder: (context, state) => const Scaffold(body: Text('People')),
      ),
    ],
  );
}

const _personAlice = PersonSummary(
  id: 1,
  name: 'Alice',
  isPinned: true,
  avatar: PersonAvatar(
    faceId: 1,
    relativePath: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
    box: ImageBox(x1: 200, y1: 150, x2: 500, y2: 450),
    imageWidth: 1200,
    imageHeight: 800,
  ),
);
