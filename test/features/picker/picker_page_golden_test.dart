import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/app/language_cubit.dart';
import 'package:phloreto/app/theme_mode_cubit.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/library/library_cubit.dart';
import 'package:phloreto/features/picker/picker_page.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../support/golden_helpers.dart';
import '../../support/library_fakes.dart';

void main() {
  setUpAll(loadGoldenFonts);

  testWidgets('Given the picker under the dark theme When rendered Then the dark scene is captured', (tester) async {
    await pumpGoldenApp(tester, const _PickerStory());

    await expectLater(find.byType(PickerPage), matchesGoldenFile('goldens/picker_dark.png'));
  });

  testWidgets('Given the picker under the light theme When rendered Then the light scene is captured', (tester) async {
    await pumpGoldenApp(tester, const _PickerStory(themeMode: ThemeMode.light), theme: AppTheme.light);

    await expectLater(find.byType(PickerPage), matchesGoldenFile('goldens/picker_light.png'));
  });

  testWidgets('Given the compact viewport When rendered Then the compact scene is captured', (tester) async {
    await pumpGoldenApp(tester, const _PickerStory(), size: const Size(720, 480));

    await expectLater(find.byType(PickerPage), matchesGoldenFile('goldens/picker_compact.png'));
  });

  testWidgets('Given a library failure When rendered Then the error scene is captured', (tester) async {
    await pumpGoldenApp(
      tester,
      const _PickerStory(
        state: LibraryState(
          status: LibraryStatus.failure,
          failure: FolderFailure(AppFailureReason.couldNotReadFolder),
          pendingPath: '/Photos',
        ),
      ),
    );

    await expectLater(find.byType(PickerPage), matchesGoldenFile('goldens/picker_error.png'));
  });

  testWidgets('Given the picker while reading image sizes When rendered Then the progress scene is captured', (
    tester,
  ) async {
    await pumpGoldenApp(
      tester,
      const _PickerStory(
        state: LibraryState(
          status: LibraryStatus.loading,
          openProgress: LibraryOpenProgress(
            phase: LibraryOpenPhase.readingImageSizes,
            imagesFound: 1234,
            waitingToScan: 1100,
            completed: 320,
            total: 1100,
          ),
        ),
      ),
      settle: false,
    );

    await expectLater(find.byType(PickerPage), matchesGoldenFile('goldens/picker_loading.png'));
  });
}

class _PickerStory extends StatelessWidget {
  const _PickerStory({this.themeMode = ThemeMode.dark, this.state = const LibraryState()});

  final ThemeMode themeMode;
  final LibraryState state;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<LibraryCubit>(create: (_) => FakeLibraryCubit(state)),
        BlocProvider<ThemeModeCubit>(create: (_) => ThemeModeCubit(themeMode)),
        BlocProvider<LanguageCubit>(create: (_) => LanguageCubit()),
      ],
      child: const PickerPage(),
    );
  }
}
