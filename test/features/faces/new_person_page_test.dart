import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/faces/new_person_page.dart';
import 'package:phloreto/features/faces/widgets/face_preview_card.dart';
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
        initialRoute: '/new-person',
        routes: {
          '/': (_) => const _HostScreen(),
          '/new-person': (_) => const NewPersonPage(relativePath: _imagePath, faceId: 7),
        },
      ),
    );
  }

  setUp(() {
    people = FakePeopleRepository(createResult: const Ok(_created));
    images = FakeImageRepository(faces: [_face()]);
    library = FakeLibraryRepository(snapshot: photosSnapshot);
    widgetUnderTest = buildPage();
    addTearDown(people.dispose);
    addTearDown(images.dispose);
    addTearDown(library.dispose);
  });

  group('create CTA', () {
    testWidgets('Given a loaded face When the name changes Then the create CTA follows canCreate', (tester) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(tester.widget<AppButton>(find.byType(AppButton)).onPressed, isNull);

      await tester.enterText(find.byType(TextField), 'Hannah');
      await tester.pump();
      expect(tester.widget<AppButton>(find.byType(AppButton)).onPressed, isNotNull);

      await tester.enterText(find.byType(TextField), '   ');
      await tester.pump();
      expect(tester.widget<AppButton>(find.byType(AppButton)).onPressed, isNull);
    });
  });

  group('create', () {
    testWidgets(
      'Given a loaded face and a name When the person is created Then the page pops and the trimmed name is forwarded',
      (tester) async {
        await tester.pumpWidget(widgetUnderTest);
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), ' Hannah ');
        await tester.pump();
        await tester.tap(find.text('Create person'));
        await tester.pumpAndSettle();

        expect(find.text('host'), findsOneWidget);
        expect(people.createCalls.single, (faceId: 7, name: 'Hannah'));
      },
    );

    testWidgets('Given a loaded face and a name When Enter is pressed Then the person is created', (tester) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Hannah');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(people.createCalls.single, (faceId: 7, name: 'Hannah'));
    });

    testWidgets(
      'Given a failing repository When the person is created Then the failure is shown and the name is kept',
      (tester) async {
        people.createResult = Err(PeopleFailure(AppFailureReason.createPersonForFace));
        await tester.pumpWidget(widgetUnderTest);
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'Hannah');
        await tester.pump();
        await tester.tap(find.text('Create person'));
        await tester.pumpAndSettle();

        expect(find.text('Could not create this person.'), findsOneWidget);
        expect(tester.widget<TextField>(find.byType(TextField)).controller?.text, 'Hannah');
        expect(tester.widget<AppButton>(find.byType(AppButton)).onPressed, isNotNull);
      },
    );
  });

  group('layout', () {
    testWidgets('Given a 720 viewport When the page renders Then the preview stacks above the form', (tester) async {
      tester.view.physicalSize = const Size(720, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(
        tester.getTopLeft(find.byType(FacePreviewCard)).dy,
        lessThan(tester.getTopLeft(find.byType(TextField)).dy),
      );
    });

    testWidgets('Given a 1024 viewport When the page renders Then the form sits beside the preview', (tester) async {
      tester.view.physicalSize = const Size(1024, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(
        tester.getTopLeft(find.byType(FacePreviewCard)).dx,
        lessThan(tester.getTopLeft(find.byType(TextField)).dx),
      );
    });

    testWidgets('Given large text When the page renders Then it does not overflow', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });

  group('loading', () {
    testWidgets('Given a face that has not loaded When the page renders Then a spinner is shown', (tester) async {
      images.never = true;

      await tester.pumpWidget(widgetUnderTest);
      await tester.pump();

      expect(find.byType(PetalSpinner), findsOneWidget);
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
const _created = PersonSummary(id: 42, name: 'Hannah', isPinned: true);

FaceDetails _face() {
  return const FaceDetails(id: 7, imageRelativePath: _imagePath, box: _box, score: 0.9);
}
