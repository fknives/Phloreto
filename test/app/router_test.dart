import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:phloreto/app/language_cubit.dart';
import 'package:phloreto/app/route_error_page.dart';
import 'package:phloreto/app/router.dart';
import 'package:phloreto/app/theme_mode_cubit.dart';
import 'package:phloreto/app/version_cubit.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/faces/new_person_page.dart';
import 'package:phloreto/features/faces/reassign_page.dart';
import 'package:phloreto/features/library/library_cubit.dart';
import 'package:phloreto/features/merge/merge_page.dart';
import 'package:phloreto/features/person/person_page.dart';
import 'package:phloreto/features/sync/scan_bloc.dart';
import 'package:phloreto/features/viewer/viewer_page.dart';
import 'package:phloreto/platform/reveal_path.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:provider/provider.dart';

import '../support/image_fakes.dart';
import '../support/library_fakes.dart';
import '../support/people_fakes.dart';
import '../support/photos_fixtures.dart';
import '../support/preferences_fakes.dart';
import '../support/sync_fakes.dart';

void main() {
  late FakeLibraryRepository libraryRepository;
  late FakePeopleRepository people;
  late FakeImageRepository images;
  late FakeSettingsRepository settings;
  late FakePreferencesRepository preferences;
  late FakeScanService scanService;
  late ScanBloc scan;
  late ThemeModeCubit themes;
  late LanguageCubit languages;
  late VersionCubit version;

  late FakeLibraryCubit library;
  late GoRouter sut;
  late Widget appUnderTest;

  Widget buildApp() {
    return MultiProvider(
      providers: [
        Provider<LibraryRepository>.value(value: libraryRepository),
        Provider<PeopleRepository>.value(value: people),
        Provider<ImageRepository>.value(value: images),
        Provider<SettingsRepository>.value(value: settings),
        Provider<PreferencesRepository>.value(value: preferences),
        Provider<ScanService>.value(value: scanService),
        Provider<GetImageDetails>(create: (context) => GetImageDetails(libraryRepository, people)),
        Provider<ImageResolver>.value(value: const FakeImageResolver()),
        Provider<RevealPathAction>.value(value: (_) async {}),
        BlocProvider<LibraryCubit>.value(value: library),
        BlocProvider<ScanBloc>.value(value: scan),
        BlocProvider<ThemeModeCubit>.value(value: themes),
        BlocProvider<LanguageCubit>.value(value: languages),
        BlocProvider<VersionCubit>.value(value: version),
      ],
      child: MaterialApp.router(debugShowCheckedModeBanner: false, theme: AppTheme.dark, routerConfig: sut),
    );
  }

  setUp(() {
    libraryRepository = FakeLibraryRepository(snapshot: photosSnapshot);
    people = FakePeopleRepository(person: _alice, people: _people, personImages: photosSnapshot.images);
    images = FakeImageRepository();
    settings = FakeSettingsRepository();
    preferences = FakePreferencesRepository();
    scanService = FakeScanService();
    scan = ScanBloc(scanService)..add(const ScanWatchStarted());
    themes = ThemeModeCubit();
    languages = LanguageCubit();
    version = VersionCubit();

    addTearDown(libraryRepository.dispose);
    addTearDown(people.dispose);
    addTearDown(images.dispose);
    addTearDown(scan.close);
    addTearDown(scanService.dispose);
    addTearDown(themes.close);
    addTearDown(languages.close);
    addTearDown(version.close);
  });

  group('closed library', () {
    setUp(() {
      library = FakeLibraryCubit(const LibraryState());
      sut = buildRouter(library: library);
      appUnderTest = buildApp();
      addTearDown(library.close);
      addTearDown(sut.dispose);
    });

    testWidgets('Given no library When a protected tab is opened Then the picker stays visible', (tester) async {
      await tester.pumpWidget(appUnderTest);
      await tester.pumpAndSettle();

      sut.go('/photos');
      await tester.pumpAndSettle();

      expect(find.text('Welcome to Phloreto'), findsOneWidget);
    });

    testWidgets('Given no library When a person route is opened Then the picker stays visible', (tester) async {
      await tester.pumpWidget(appUnderTest);
      await tester.pumpAndSettle();

      sut.go('/people/12');
      await tester.pumpAndSettle();

      expect(find.text('Welcome to Phloreto'), findsOneWidget);
    });
  });

  group('open library', () {
    setUp(() {
      library = FakeLibraryCubit(const LibraryState(status: LibraryStatus.ready, snapshot: photosSnapshot));
      sut = buildRouter(library: library);
      appUnderTest = buildApp();
      addTearDown(library.close);
      addTearDown(sut.dispose);
    });

    testWidgets('Given an open library When the app starts Then it opens the photos route', (tester) async {
      await tester.pumpWidget(appUnderTest);
      await tester.pumpAndSettle();

      expect(_location(sut), '/photos');
    });

    testWidgets('Given a library image route When opened Then the viewer is built', (tester) async {
      await tester.pumpWidget(appUnderTest);
      await tester.pumpAndSettle();

      sut.go('/photos/Fatal_Error_2020.jpg');
      await tester.pumpAndSettle();

      final viewer = tester.widget<ViewerPage>(find.byType(ViewerPage));
      expect(viewer.relativePath, 'Fatal_Error_2020.jpg');
    });

    testWidgets('Given a person image route When opened Then the viewer uses the person scope and order', (
      tester,
    ) async {
      await tester.pumpWidget(appUnderTest);
      await tester.pumpAndSettle();

      sut.go('/people/1/images/Fatal_Error_2020.jpg?order=newest');
      await tester.pumpAndSettle();

      final viewer = tester.widget<ViewerPage>(find.byType(ViewerPage));
      expect(viewer.relativePath, 'Fatal_Error_2020.jpg');
      expect(viewer.scope, const PersonScope(1, order: ImageOrder.newest));
    });

    testWidgets('Given a person route When opened Then the person page is built', (tester) async {
      await tester.pumpWidget(appUnderTest);
      await tester.pumpAndSettle();

      sut.go('/people/1');
      await tester.pumpAndSettle();

      expect(tester.widget<PersonPage>(find.byType(PersonPage)).personId, 1);
    });

    testWidgets('Given a merge route When opened Then the merge page is built', (tester) async {
      await tester.pumpWidget(appUnderTest);
      await tester.pumpAndSettle();

      sut.go('/people/1/merge');
      await tester.pumpAndSettle();

      expect(tester.widget<MergePage>(find.byType(MergePage)).personId, 1);
    });

    testWidgets('Given a reassign route When opened Then the reassign page is built', (tester) async {
      await tester.pumpWidget(appUnderTest);
      await tester.pumpAndSettle();

      sut.go('/photos/Fatal_Error_2020.jpg/faces/7/reassign');
      await tester.pumpAndSettle();

      final page = tester.widget<ReassignPage>(find.byType(ReassignPage));
      expect(page.relativePath, 'Fatal_Error_2020.jpg');
      expect(page.faceId, 7);
    });

    testWidgets('Given a new-person route When opened Then the new-person page is built', (tester) async {
      await tester.pumpWidget(appUnderTest);
      await tester.pumpAndSettle();

      sut.go('/photos/Fatal_Error_2020.jpg/faces/7/new-person');
      await tester.pumpAndSettle();

      final page = tester.widget<NewPersonPage>(find.byType(NewPersonPage));
      expect(page.relativePath, 'Fatal_Error_2020.jpg');
      expect(page.faceId, 7);
    });

    testWidgets('Given an unknown route When opened Then the error page is shown', (tester) async {
      await tester.pumpWidget(appUnderTest);
      await tester.pumpAndSettle();

      sut.go('/not-a-route');
      await tester.pumpAndSettle();

      expect(find.byType(RouteErrorPage), findsOneWidget);
      expect(find.text('Screen not found'), findsOneWidget);
      expect(find.byType(AppErrorState), findsOneWidget);
    });

    testWidgets('Given the error page When Go to Photos is tapped Then the photos route opens', (tester) async {
      await tester.pumpWidget(appUnderTest);
      await tester.pumpAndSettle();

      sut.go('/not-a-route');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Go to Photos'));
      await tester.pumpAndSettle();

      expect(_location(sut), '/photos');
    });
  });

  group('refresh stream', () {
    test('Given a stream When it emits Then the router refresh notifier fires', () async {
      final updates = StreamController<int>.broadcast();
      final refresh = GoRouterRefreshStream(updates.stream);
      var calls = 0;
      refresh.addListener(() => calls++);

      expect(calls, 0);
      updates.add(1);
      await pumpEventQueue();
      expect(calls, 1);

      refresh.dispose();
      updates.add(2);
      await pumpEventQueue();
      expect(calls, 1);
      await updates.close();
    });
  });
}

String _location(GoRouter router) => router.state.uri.toString();

const _alice = PersonSummary(id: 1, name: 'Alice', isPinned: true);
const _bob = PersonSummary(id: 2, name: 'Bob', isPinned: false);
const _people = [_alice, _bob];
