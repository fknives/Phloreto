import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/app/language_cubit.dart';
import 'package:phloreto/app/theme_mode_cubit.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/library/library_cubit.dart';
import 'package:phloreto/features/picker/picker_page.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../support/library_fakes.dart';

void main() {
  late FakeLibraryCubit library;
  late ThemeModeCubit themes;
  late LanguageCubit languages;
  late Widget widgetUnderTest;

  Widget buildPage() {
    return MultiBlocProvider(
      providers: [
        BlocProvider<LibraryCubit>.value(value: library),
        BlocProvider<ThemeModeCubit>.value(value: themes),
        BlocProvider<LanguageCubit>.value(value: languages),
      ],
      child: MaterialApp(debugShowCheckedModeBanner: false, theme: AppTheme.dark, home: const PickerPage()),
    );
  }

  setUp(() {
    library = FakeLibraryCubit();
    themes = ThemeModeCubit();
    languages = LanguageCubit();
    widgetUnderTest = buildPage();
    addTearDown(library.close);
    addTearDown(themes.close);
    addTearDown(languages.close);
  });

  group('theme', () {
    testWidgets('Given the dark theme When the theme button is tapped Then the theme cycles system, dark and light', (
      tester,
    ) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.byTooltip('Theme: system'), findsOneWidget);
      await tester.tap(find.byTooltip('Theme: system'));
      await tester.pump();
      expect(themes.state, ThemeMode.dark);
      expect(find.byTooltip('Theme: dark'), findsOneWidget);

      await tester.tap(find.byTooltip('Theme: dark'));
      await tester.pump();
      expect(themes.state, ThemeMode.light);
      expect(find.byTooltip('Theme: light'), findsOneWidget);
    });
  });

  group('language', () {
    testWidgets(
      'Given the system language When the language button is tapped Then it cycles system, English and Hungarian',
      (tester) async {
        await tester.pumpWidget(widgetUnderTest);
        await tester.pumpAndSettle();

        expect(find.byTooltip('Language: system'), findsOneWidget);
        await tester.tap(find.byTooltip('Language: system'));
        await tester.pump();
        expect(languages.state, const Locale('en'));
        expect(find.byTooltip('Language: English'), findsOneWidget);

        await tester.tap(find.byTooltip('Language: English'));
        await tester.pump();
        expect(languages.state, const Locale('hu'));
        expect(find.byTooltip('Language: Hungarian'), findsOneWidget);

        await tester.tap(find.byTooltip('Language: Hungarian'));
        await tester.pump();
        expect(languages.state, isNull);
        expect(find.byTooltip('Language: system'), findsOneWidget);
      },
    );
  });

  group('pick', () {
    testWidgets(
      'Given the idle picker When Select folder is tapped Then pick is called and the picking state is shown',
      (tester) async {
        await tester.pumpWidget(widgetUnderTest);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Select folder…'));
        await tester.pump();

        expect(library.pickCalls, 1);
        expect(find.text('Waiting for folder…'), findsOneWidget);
        expect(find.byType(PetalSpinner), findsOneWidget);
      },
    );

    testWidgets('Given the library is opening When the picker renders Then the opening label is shown', (tester) async {
      library.seed(const LibraryState(status: LibraryStatus.loading));

      await tester.pumpWidget(widgetUnderTest);
      await tester.pump();

      expect(find.text('Opening library…'), findsOneWidget);
    });

    testWidgets('Given folder scanning When the picker renders Then the scanning label is shown', (tester) async {
      library.seed(
        const LibraryState(
          status: LibraryStatus.loading,
          openProgress: LibraryOpenProgress(phase: LibraryOpenPhase.scanningFolder),
        ),
      );

      await tester.pumpWidget(widgetUnderTest);
      await tester.pump();

      expect(find.text('Scanning folder…'), findsOneWidget);
      expect(find.text('Opening library…'), findsNothing);
    });

    testWidgets('Given images found When the picker renders Then the image count is shown', (tester) async {
      library.seed(
        const LibraryState(
          status: LibraryStatus.loading,
          openProgress: LibraryOpenProgress(phase: LibraryOpenPhase.openingLibrary, imagesFound: 1234),
        ),
      );

      await tester.pumpWidget(widgetUnderTest);
      await tester.pump();

      expect(find.text('Opening library…'), findsOneWidget);
      expect(find.text('1,234 images'), findsOneWidget);
    });

    testWidgets('Given image size reading When the picker renders Then the batched progress is shown', (tester) async {
      library.seed(
        const LibraryState(
          status: LibraryStatus.loading,
          openProgress: LibraryOpenProgress(
            phase: LibraryOpenPhase.readingImageSizes,
            imagesFound: 1234,
            waitingToScan: 1100,
            completed: 320,
            total: 1100,
          ),
        ),
      );

      await tester.pumpWidget(widgetUnderTest);
      await tester.pump();

      expect(find.text('Reading image sizes…'), findsOneWidget);
      expect(find.text('1,100 waiting to scan · 320 / 1,100 sizes read'), findsOneWidget);
    });

    testWidgets('Given a compact picker with size progress When rendered Then it does not overflow', (tester) async {
      tester.view.physicalSize = const Size(720, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      library.seed(
        const LibraryState(
          status: LibraryStatus.loading,
          openProgress: LibraryOpenProgress(
            phase: LibraryOpenPhase.readingImageSizes,
            imagesFound: 123456,
            waitingToScan: 123456,
            completed: 12345,
            total: 123456,
          ),
        ),
      );

      await tester.pumpWidget(widgetUnderTest);
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.takeException(), isNull);
      expect(find.textContaining('waiting to scan'), findsOneWidget);
    });
  });

  group('failure', () {
    testWidgets('Given a failed folder When the picker renders Then the error and retry are shown', (tester) async {
      library.seed(_failedFolder);

      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.text('Could not open this folder'), findsOneWidget);
      expect(find.text('Could not read this folder.'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Choose another folder…'), findsOneWidget);
    });

    testWidgets('Given a failed folder When Try again is tapped Then retry is called', (tester) async {
      library.seed(_failedFolder);
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Try again'));
      await tester.tap(find.text('Try again'));
      await tester.pump();

      expect(library.retryCalls, 1);
    });

    testWidgets('Given a failed folder When Choose another folder is tapped Then pick is called and picking is shown', (
      tester,
    ) async {
      library.seed(_failedFolder);
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Choose another folder…'));
      await tester.tap(find.text('Choose another folder…'));
      await tester.pump();

      expect(library.pickCalls, 1);
      expect(find.text('Waiting for folder…'), findsOneWidget);
    });

    testWidgets('Given a failure without a pending path When the picker renders Then retry is hidden', (tester) async {
      library.seed(
        const LibraryState(
          status: LibraryStatus.failure,
          failure: PlatformFailure(AppFailureReason.folderPickerFailed),
        ),
      );

      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.text('The folder picker could not be opened. Try again.'), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
      expect(find.text('Choose another folder…'), findsOneWidget);
    });
  });
}

const _failedFolder = LibraryState(
  status: LibraryStatus.failure,
  failure: FolderFailure(AppFailureReason.couldNotReadFolder),
  pendingPath: '/Photos',
);
