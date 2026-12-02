import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/sync/scan_bloc.dart';
import 'package:phloreto/features/sync/sync_bloc/sync_bloc.dart';
import 'package:phloreto/features/sync/sync_page.dart';

import '../../support/golden_helpers.dart';
import '../../support/library_fakes.dart';
import '../../support/photos_fixtures.dart';
import '../../support/sync_fakes.dart';

void main() {
  setUpAll(loadGoldenFonts);

  testWidgets('Given the sync page under the dark theme When rendered Then the scene is captured', (tester) async {
    final library = FakeLibraryRepository(snapshot: photosSnapshot);
    addTearDown(library.dispose);
    final settings = FakeSettingsRepository(stats: _storage);
    final scan = FakeScanService();
    final sync = SyncBloc(library, settings, scan, initialState: _state);
    final scanBloc = ScanBloc(scan);
    addTearDown(sync.close);
    addTearDown(scanBloc.close);
    addTearDown(scan.dispose);

    await pumpGoldenApp(
      tester,
      Scaffold(
        body: BlocProvider<ScanBloc>.value(
          value: scanBloc,
          child: BlocProvider<SyncBloc>.value(value: sync, child: const SyncPageBody()),
        ),
      ),
      size: const Size(1280, 1000),
      precache: photoPrecacheProviders(width: 300),
    );

    await expectLater(find.byType(SyncPageBody), matchesGoldenFile('goldens/sync_dark.png'));
  });
}

const _storage = StorageSummary(
  faceCount: 2345,
  personCount: 87,
  namedPersonCount: 6,
  databaseBytes: 13002342,
  walBytes: 1048576,
  indexBytes: 8493466,
);

const _mockConfig = RecognitionConfig(minScore: 0.7, nmsThreshold: 0.4, maxDistance: 0.67, minFaces: 3);

const _state = SyncState(
  snapshot: photosSnapshot,
  storage: _storage,
  config: _mockConfig,
  draft: _mockConfig,
  loading: false,
);
