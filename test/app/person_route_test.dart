import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:phloreto/app/language_cubit.dart';
import 'package:phloreto/app/router.dart';
import 'package:phloreto/app/theme_mode_cubit.dart';
import 'package:phloreto/app/version_cubit.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/library/library_cubit.dart';
import 'package:phloreto/features/person/person_bloc.dart';
import 'package:phloreto/features/person/person_page.dart';
import 'package:phloreto/features/sync/scan_bloc.dart';
import 'package:phloreto/platform/reveal_path.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:provider/provider.dart';

import '../support/image_fakes.dart';
import '../support/library_fakes.dart';
import '../support/people_fakes.dart';
import '../support/photos_fixtures.dart';
import '../support/preferences_fakes.dart';
import '../support/sync_fakes.dart';

/// Person pages own a [PersonBloc] bound to the id in the route.
/// A `go` between two people must build a fresh page, not update the previous one.
void main() {
  late FakeLibraryRepository libraryRepository;
  late FakePeopleRepository people;
  late FakeImageRepository images;
  late FakeScanService scan;
  late FakeLibraryCubit library;
  late GoRouter router;
  late Widget widgetUnderTest;

  setUp(() {
    libraryRepository = FakeLibraryRepository(snapshot: photosSnapshot);
    people = FakePeopleRepository(personBuilder: _person, personImages: photosSnapshot.images);
    images = FakeImageRepository(faces: _faces());
    scan = FakeScanService();
    library = FakeLibraryCubit(const LibraryState(status: LibraryStatus.ready, snapshot: photosSnapshot));
    router = buildRouter(library: library);
    widgetUnderTest = MultiProvider(
      providers: [
        Provider<LibraryRepository>.value(value: libraryRepository),
        Provider<PeopleRepository>.value(value: people),
        Provider<ImageRepository>.value(value: images),
        Provider<GetImageDetails>(create: (context) => GetImageDetails(libraryRepository, people)),
        Provider<ImageResolver>.value(value: const FakeImageResolver()),
        Provider<RevealPathAction>.value(value: (_) async {}),
        Provider<PreferencesRepository>.value(value: FakePreferencesRepository()),
        Provider<ScanService>.value(value: scan),
        BlocProvider<LibraryCubit>.value(value: library),
        BlocProvider<ScanBloc>(create: (context) => ScanBloc(scan)),
        BlocProvider<ThemeModeCubit>(create: (_) => ThemeModeCubit()),
        BlocProvider<LanguageCubit>(create: (_) => LanguageCubit()),
        BlocProvider<VersionCubit>(create: (_) => VersionCubit()),
      ],
      child: MaterialApp.router(debugShowCheckedModeBanner: false, theme: AppTheme.dark, routerConfig: router),
    );

    addTearDown(libraryRepository.dispose);
    addTearDown(people.dispose);
    addTearDown(images.dispose);
    addTearDown(scan.dispose);
    addTearDown(library.close);
    addTearDown(router.dispose);
  });

  testWidgets('Given a person image When switching people twice Then each route binds the right person', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    router.push('/people/1');
    await tester.pumpAndSettle();
    router.push('/people/1/images/Fatal_Error_2020.jpg');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('viewer-face-hit-11')));
    await tester.pumpAndSettle();
    expect(_location(router), '/people/2');
    expect(_boundPersonId(tester), 2);

    // This page was reached with `go`, so its route was built from the
    // `/people/:personId` pattern. Switching again must still rebind the bloc.
    router.push('/people/2/images/Fatal_Error_2020.jpg');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('viewer-face-hit-10')));
    await tester.pumpAndSettle();
    expect(_location(router), '/people/1');
    expect(_boundPersonId(tester), 1);
  });
}

String _location(GoRouter router) => router.routerDelegate.currentConfiguration.uri.toString();

int _boundPersonId(WidgetTester tester) {
  final page = find.byType(PersonPage);
  final context = tester.element(find.descendant(of: page, matching: find.byType(Scaffold)).first);
  return context.read<PersonBloc>().personId;
}

PersonSummary _person(int id) => PersonSummary(id: id, name: 'Person$id', isPinned: false);

List<FaceDetails> _faces() {
  return [
    FaceDetails(
      id: 10,
      imageRelativePath: 'Fatal_Error_2020.jpg',
      box: const ImageBox(x1: 80, y1: 120, x2: 280, y2: 520),
      score: 0.99,
      person: _person(1),
    ),
    FaceDetails(
      id: 11,
      imageRelativePath: 'Fatal_Error_2020.jpg',
      box: const ImageBox(x1: 320, y1: 160, x2: 520, y2: 560),
      score: 0.95,
      person: _person(2),
    ),
  ];
}
