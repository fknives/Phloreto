import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/faces/reassign_page.dart';
import 'package:phloreto/features/shared/person_picker_row.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:provider/provider.dart';

import '../../support/image_fakes.dart';
import '../../support/library_fakes.dart';
import '../../support/people_fakes.dart';
import '../../support/photos_fixtures.dart';

void main() {
  late FakePeopleRepository people;
  late FakeImageRepository images;
  late FakeLibraryRepository library;
  late Widget widgetUnderTest;

  Widget buildPage() {
    return MultiProvider(
      providers: [
        Provider<PeopleRepository>.value(value: people),
        Provider<ImageRepository>.value(value: images),
        Provider<GetImageDetails>.value(value: GetImageDetails(library, people)),
        Provider<ImageResolver>.value(value: const FakeImageResolver.transparent()),
      ],
      child: MaterialApp(
        theme: AppTheme.dark,
        initialRoute: '/reassign',
        routes: {
          '/': (_) => const _HostScreen(),
          '/reassign': (_) => const ReassignPage(relativePath: _imagePath, faceId: 7),
        },
      ),
    );
  }

  setUp(() {
    people = FakePeopleRepository(people: _people);
    images = FakeImageRepository(faces: [_face()]);
    library = FakeLibraryRepository(snapshot: photosSnapshot);
    widgetUnderTest = buildPage();
    addTearDown(people.dispose);
    addTearDown(images.dispose);
    addTearDown(library.dispose);
  });

  group('search', () {
    testWidgets('Given no matching people When a query is entered Then the no-results message is shown', (
      tester,
    ) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump();

      expect(find.text('No people match your search.'), findsOneWidget);
    });

    testWidgets('Given the loaded people When a query matches a name Then only that row is shown', (tester) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'bo');
      await tester.pump();

      expect(find.byType(PersonPickerRow), findsOneWidget);
      expect(find.text('Carol'), findsNothing);
    });
  });

  group('assignment', () {
    testWidgets('Given a selected person When assignment is confirmed Then the success message is shown', (
      tester,
    ) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Bob'));
      await tester.pump();
      expect(find.text('Assign to Bob'), findsOneWidget);

      await tester.tap(find.text('Assign to Bob'));
      await tester.pumpAndSettle();

      expect(find.text('Face assigned to Bob'), findsOneWidget);
      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('Bob'), findsOneWidget);
      expect(find.text('Assign face'), findsOneWidget);
    });

    testWidgets('Given a failing repository When assignment is confirmed Then the failure is shown', (tester) async {
      people.assignResult = Err(PeopleFailure(AppFailureReason.assignFace));
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Bob'));
      await tester.pump();
      await tester.tap(find.text('Assign to Bob'));
      await tester.pumpAndSettle();

      expect(find.text('Could not move this face.'), findsOneWidget);
    });

    testWidgets('Given a failure message When assignment is retried Then the success message is shown', (tester) async {
      people.assignResult = Err(PeopleFailure(AppFailureReason.assignFace));
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bob'));
      await tester.pump();
      await tester.tap(find.text('Assign to Bob'));
      await tester.pumpAndSettle();
      expect(find.text('Could not move this face.'), findsOneWidget);

      people.assignResult = const Ok(null);
      await tester.tap(find.text('Assign to Bob'));
      await tester.pumpAndSettle();

      expect(find.text('Face assigned to Bob'), findsOneWidget);
    });

    testWidgets('Given a failure message When Create a new person is tapped Then the failure is cleared', (
      tester,
    ) async {
      people.assignResult = Err(PeopleFailure(AppFailureReason.assignFace));
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Bob'));
      await tester.pump();
      await tester.tap(find.text('Assign to Bob'));
      await tester.pumpAndSettle();
      expect(find.text('Could not move this face.'), findsOneWidget);

      await tester.tap(find.text('Create a new person…'));
      await tester.pump();

      expect(find.text('Could not move this face.'), findsNothing);
    });
  });

  group('layout', () {
    testWidgets('Given many people When the view renders Then the create row stays in the header', (tester) async {
      people.people = [
        _alice,
        for (var index = 0; index < 100; index++)
          PersonSummary(id: 100 + index, name: 'Person $index', isPinned: false),
      ];

      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      final create = find.text('Create a new person…');
      expect(create, findsOneWidget);
      expect(tester.getTopLeft(create).dy, lessThan(600));
    });

    testWidgets('Given many people When the rows scroll Then the create row and search stay fixed', (tester) async {
      people.people = [
        _alice,
        for (var index = 0; index < 100; index++)
          PersonSummary(id: 100 + index, name: 'Person $index', isPinned: false),
      ];
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      final createBefore = tester.getTopLeft(find.text('Create a new person…')).dy;
      final searchBefore = tester.getTopLeft(find.byType(TextField)).dy;

      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pump();

      expect(tester.getTopLeft(find.text('Create a new person…')).dy, closeTo(createBefore, 0.5));
      expect(tester.getTopLeft(find.byType(TextField)).dy, closeTo(searchBefore, 0.5));
    });

    testWidgets('Given many people and large text When the view renders Then it does not overflow', (tester) async {
      people.people = [
        _alice,
        for (var index = 0; index < 100; index++)
          PersonSummary(id: 100 + index, name: 'Person $index', isPinned: false),
      ];
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Create a new person…'), findsOneWidget);
    });
  });

  group('loading', () {
    testWidgets('Given a face that has not loaded When the page renders Then a spinner is shown', (tester) async {
      images.never = true;

      await tester.pumpWidget(widgetUnderTest);
      await tester.pump();

      expect(find.byType(PetalSpinner), findsOneWidget);
      expect(find.text('Assign face to a person'), findsOneWidget);
    });

    testWidgets('Given a face load failure When the page renders Then the error and retry are shown', (tester) async {
      images.result = Err(ImageFailure(AppFailureReason.readFaces));

      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.text('Could not open this face'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });
  });

  group('navigation', () {
    testWidgets('Given the page is open When Escape is pressed Then the page closes', (tester) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(find.text('host'), findsOneWidget);
    });
  });
}

class _HostScreen extends StatelessWidget {
  const _HostScreen();

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('host')));
}

const _imagePath = 'A_Dal_2019_Fatal_Error_2019-02-16.jpg';
const _box = ImageBox(x1: 0, y1: 0, x2: 10, y2: 10);

PersonSummary _person(int id, String name) {
  return PersonSummary(
    id: id,
    name: name,
    isPinned: id == 1,
    avatar: PersonAvatar(faceId: id, relativePath: 'face-$id.jpg', box: _box, imageWidth: 10, imageHeight: 10),
  );
}

final _alice = _person(1, 'Alice');
final _bob = _person(2, 'Bob');
final _carol = _person(3, 'Carol');
final _people = [_alice, _bob, _carol];

FaceDetails _face() {
  return FaceDetails(id: 7, imageRelativePath: _imagePath, box: _box, score: 0.9, person: _alice);
}
