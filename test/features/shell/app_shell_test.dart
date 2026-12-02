import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:phloreto/app/language_cubit.dart';
import 'package:phloreto/app/theme_mode_cubit.dart';
import 'package:phloreto/app/version_cubit.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/library/library_cubit.dart';
import 'package:phloreto/features/shell/app_shell.dart';
import 'package:phloreto/features/shell/cross_fade_branch_container.dart';
import 'package:phloreto/features/sync/scan_bloc.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:provider/provider.dart';

import '../../support/library_fakes.dart';
import '../../support/photos_fixtures.dart';
import '../../support/sync_fakes.dart';

void main() {
  late FakeLibraryCubit library;
  late FakeScanService scanService;
  late ScanBloc scan;
  late ThemeModeCubit themes;
  late LanguageCubit languages;
  late VersionCubit version;
  late GoRouter router;
  late Widget widgetUnderTest;

  Widget buildPage() {
    return MultiProvider(
      providers: [
        BlocProvider<LibraryCubit>.value(value: library),
        BlocProvider<ScanBloc>.value(value: scan),
        BlocProvider<ThemeModeCubit>.value(value: themes),
        BlocProvider<LanguageCubit>.value(value: languages),
        BlocProvider<VersionCubit>.value(value: version),
      ],
      child: MaterialApp.router(theme: AppTheme.dark, debugShowCheckedModeBanner: false, routerConfig: router),
    );
  }

  setUp(() {
    library = FakeLibraryCubit(const LibraryState(status: LibraryStatus.ready, snapshot: photosSnapshot));
    scanService = FakeScanService();
    scan = ScanBloc(
      scanService,
      initialState: const ScanState(progress: ScanProgress(phase: ScanPhase.running, total: 100, processed: 40)),
    );
    themes = ThemeModeCubit();
    languages = LanguageCubit();
    version = VersionCubit();
    router = _buildRouter();
    widgetUnderTest = buildPage();

    addTearDown(scanService.dispose);
    addTearDown(scan.close);
    addTearDown(library.close);
    addTearDown(themes.close);
    addTearDown(languages.close);
    addTearDown(version.close);
    addTearDown(router.dispose);
  });

  group('navigation', () {
    testWidgets('Given the photos branch When People is selected Then the people branch is active', (tester) async {
      _setViewport(tester, const Size(1280, 800));
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();
      expect(router.routerDelegate.currentConfiguration.uri.toString(), '/photos');

      await tester.tap(find.text('People'));
      await tester.pumpAndSettle();

      expect(router.routerDelegate.currentConfiguration.uri.toString(), '/people');
      expect(tester.widget<CrossFadeBranchContainer>(find.byType(CrossFadeBranchContainer)).currentIndex, 1);
    });
  });

  group('rail', () {
    testWidgets('Given a missing count When the shell renders Then the sync badge shows it', (tester) async {
      _setViewport(tester, const Size(1280, 800));
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.descendant(of: find.byType(AppRail), matching: find.text('4')), findsOneWidget);
    });

    testWidgets('Given a running scan When the shell renders Then the rail shows its progress', (tester) async {
      _setViewport(tester, const Size(1280, 800));
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.byTooltip('40 / 100'), findsOneWidget);
    });
  });

  group('theme', () {
    testWidgets('Given the system theme When the theme button is tapped Then the theme cycles', (tester) async {
      _setViewport(tester, const Size(1280, 800));
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.byTooltip('Theme: system'), findsOneWidget);
      await tester.tap(find.byTooltip('Theme: system'));
      await tester.pump();

      expect(themes.state, ThemeMode.dark);
      expect(find.byTooltip('Theme: dark'), findsOneWidget);
    });
  });

  group('language', () {
    testWidgets('Given the system language When the language button is tapped Then the language cycles', (
      tester,
    ) async {
      _setViewport(tester, const Size(1280, 800));
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.byTooltip('Language: system'), findsOneWidget);
      await tester.tap(find.byTooltip('Language: system'));
      await tester.pump();

      expect(languages.state, const Locale('en'));
      expect(find.byTooltip('Language: English'), findsOneWidget);
    });
  });
}

GoRouter _buildRouter() {
  Widget branch(String label) => Scaffold(body: Center(child: Text(label)));

  return GoRouter(
    initialLocation: '/photos',
    routes: [
      StatefulShellRoute(
        pageBuilder: (context, state, navigationShell) => MaterialPage(
          key: state.pageKey,
          child: AppShell(navigationShell: navigationShell),
        ),
        navigatorContainerBuilder: (context, navigationShell, children) =>
            CrossFadeBranchContainer(currentIndex: navigationShell.currentIndex, children: children),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/photos', builder: (context, state) => branch('photos branch'))],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/people', builder: (context, state) => branch('people branch'))],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/sync', builder: (context, state) => branch('sync branch'))],
          ),
        ],
      ),
    ],
  );
}

void _setViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
