import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/photos/photos_page.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:provider/provider.dart';

import '../../support/golden_helpers.dart';
import '../../support/image_fakes.dart';
import '../../support/library_fakes.dart';
import '../../support/photos_fixtures.dart';

void main() {
  setUpAll(loadGoldenFonts);

  testWidgets('Given the photos page under the dark theme When rendered Then the grid is captured', (tester) async {
    await pumpGoldenApp(tester, _photos(), precache: photoPrecacheProviders(width: 512));

    await expectLater(find.byType(PhotosPage), matchesGoldenFile('goldens/photos_dark.png'));
  });

  testWidgets('Given the compact viewport When rendered Then the compact grid is captured', (tester) async {
    await pumpGoldenApp(tester, _photos(), size: const Size(720, 480), precache: photoPrecacheProviders(width: 768));

    await expectLater(find.byType(PhotosPage), matchesGoldenFile('goldens/photos_compact.png'));
  });
}

Widget _photos() {
  return MultiProvider(
    providers: [
      Provider<LibraryRepository>(
        create: (_) => FakeLibraryRepository(snapshot: photosSnapshot),
        dispose: (_, repository) => unawaited(repository.dispose()),
      ),
      Provider<ImageResolver>.value(value: const FakeImageResolver()),
    ],
    child: const Scaffold(body: PhotosPage()),
  );
}
