import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/library/library_cubit.dart';
import 'package:phloreto/features/photos/photos_page.dart';
import 'package:phloreto/features/shell/app_shell.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:provider/provider.dart';

import '../../support/golden_helpers.dart';
import '../../support/image_fakes.dart';
import '../../support/library_fakes.dart';
import '../../support/photos_fixtures.dart';

void main() {
  setUpAll(loadGoldenFonts);

  testWidgets('Given the shell with photos under the dark theme When rendered Then the dark scene is captured', (
    tester,
  ) async {
    await pumpGoldenApp(
      tester,
      _shell(
        selectedIndex: 0,
        missingCount: 4,
        scanFraction: 1200 / 1234,
        scanLabel: '1,200 / 1,234',
        child: _photos(),
      ),
      precache: photoPrecacheProviders(width: 384),
    );

    await expectLater(find.byType(AppShellView), matchesGoldenFile('goldens/shell_photos_dark.png'));
  });

  testWidgets('Given the compact viewport When rendered Then the compact shell scene is captured', (tester) async {
    await pumpGoldenApp(
      tester,
      _shell(selectedIndex: 0, missingCount: 4, child: _photos()),
      size: const Size(720, 480),
      precache: photoPrecacheProviders(width: 640),
    );

    await expectLater(find.byType(AppShellView), matchesGoldenFile('goldens/shell_photos_compact.png'));
  });
}

Widget _photos({LibraryState state = const LibraryState(status: LibraryStatus.ready, snapshot: photosSnapshot)}) {
  return MultiProvider(
    providers: [
      Provider<LibraryRepository>(
        create: (_) => FakeLibraryRepository(snapshot: state.snapshot),
        dispose: (_, repository) => unawaited(repository.dispose()),
      ),
      Provider<ImageResolver>.value(value: const FakeImageResolver()),
    ],
    child: const PhotosPage(),
  );
}

Widget _shell({
  required Widget child,
  required int selectedIndex,
  int missingCount = 0,
  double? scanFraction,
  String? scanLabel,
}) {
  return Builder(
    builder: (context) {
      final layout = context.layout;
      return AppShellView(
        rail: AppRail(
          compact: layout.isCompact,
          width: layout.railWidth,
          selectedIndex: selectedIndex,
          onSelect: (_) {},
          version: 'v0.1.0',
          progress: scanFraction,
          progressLabel: scanLabel,
          themeModeLabel: _themeModeLabel,
          items: [
            const AppRailItem(icon: Symbols.photo_library_rounded, label: 'Photos'),
            const AppRailItem(icon: Symbols.people_rounded, label: 'People'),
            AppRailItem(
              icon: Symbols.sync_rounded,
              label: 'Sync',
              badgeLabel: missingCount > 0 ? '$missingCount' : null,
            ),
          ],
        ),
        child: child,
      );
    },
  );
}

String _themeModeLabel(ThemeMode mode) {
  return switch (mode) {
    ThemeMode.system => 'Theme: system',
    ThemeMode.light => 'Theme: light',
    ThemeMode.dark => 'Theme: dark',
  };
}
