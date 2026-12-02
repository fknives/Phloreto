import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/person/person_page.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:provider/provider.dart';

import '../../support/image_fakes.dart';
import '../../support/people_fakes.dart';
import '../../support/photos_fixtures.dart';

void main() {
  late FakePeopleRepository repository;
  late GoRouter router;
  late Widget widgetUnderTest;

  Widget buildPage() {
    return MultiProvider(
      providers: [
        Provider<PeopleRepository>.value(value: repository),
        Provider<ImageResolver>.value(value: const FakeImageResolver()),
      ],
      child: MaterialApp.router(theme: AppTheme.dark, debugShowCheckedModeBanner: false, routerConfig: router),
    );
  }

  setUp(() {
    repository = FakePeopleRepository(person: _alice, images: photosSnapshot.images);
    router = _buildRouter();
    widgetUnderTest = buildPage();
    addTearDown(repository.dispose);
    addTearDown(router.dispose);
  });

  group('navigation', () {
    testWidgets('Given a loaded person When an image is tapped Then the viewer route opens', (tester) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('A_Dal_2019_Fatal_Error_2019-02-16.jpg')));
      await tester.pumpAndSettle();

      expect(find.text('Image A_Dal_2019_Fatal_Error_2019-02-16.jpg'), findsOneWidget);
    });

    testWidgets('Given a loaded person When Merge is tapped Then the merge route opens', (tester) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Merge…'));
      await tester.pumpAndSettle();

      expect(find.text('Merge 1'), findsOneWidget);
    });

    testWidgets('Given a loaded person When Back is tapped Then the people route is shown', (tester) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.text('People'), findsOneWidget);
    });

    testWidgets('Given the page is open When Escape is pressed Then the page closes', (tester) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(find.text('People'), findsOneWidget);
    });

    testWidgets('Given an edited name When Escape is pressed Then the name is cancelled before the page closes', (
      tester,
    ) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Hannah');

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(repository.renameCalls, isEmpty);
      expect(_nameText(tester), 'Alice');
      expect(find.text('People'), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(find.text('People'), findsOneWidget);
    });
  });

  group('rename', () {
    testWidgets('Given a loaded person When Enter is pressed Then the new name is saved', (tester) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Hannah');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(repository.renameCalls, [(1, 'Hannah')]);
      expect(_nameText(tester), 'Hannah');
    });

    testWidgets('Given a loaded person When focus leaves the field Then the new name is saved', (tester) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Hannah');
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();

      expect(repository.renameCalls, [(1, 'Hannah')]);
      expect(_nameText(tester), 'Hannah');
    });

    testWidgets('Given a loaded person When the name is cleared Then the pin is kept', (tester) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(repository.renameCalls, [(1, null)]);
      expect(_nameText(tester), isEmpty);
      expect(_nameField(tester).decoration?.hintText, 'Unnamed');
      expect(find.text('6 images · pinned'), findsOneWidget);
      expect(find.byTooltip('Unpin person — allow regrouping to rebuild them automatically.'), findsOneWidget);
    });

    testWidgets('Given a rename failure When the name is saved Then the field reverts', (tester) async {
      repository.renameFailure = PeopleFailure(AppFailureReason.renamePerson);
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Hannah');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text(const En().failureMessage(AppFailureReason.renamePerson)), findsOneWidget);
      expect(_nameText(tester), 'Alice');
    });
  });

  group('pin', () {
    testWidgets('Given a pinned person When the pin is tapped Then the person is unpinned', (tester) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Symbols.push_pin_rounded));
      await tester.pumpAndSettle();

      expect(repository.pinCalls, [(1, false)]);
      expect(find.text('6 images'), findsOneWidget);
      expect(find.text('6 images · pinned'), findsNothing);
      expect(
        find.byTooltip('Pin person — keep their name, avatar and faces when people are regrouped.'),
        findsOneWidget,
      );
    });

    testWidgets('Given a pin failure When the pin is tapped Then the failure stays on the page', (tester) async {
      repository.pinFailure = PeopleFailure(AppFailureReason.setPinned);
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Symbols.push_pin_rounded));
      await tester.pumpAndSettle();

      expect(find.text(const En().failureMessage(AppFailureReason.setPinned)), findsOneWidget);
      expect(find.text('6 images · pinned'), findsOneWidget);
    });
  });

  group('gallery', () {
    testWidgets('Given no images When the page renders Then the empty gallery is shown', (tester) async {
      repository.images = const [];
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.text('No images yet'), findsOneWidget);
      expect(find.byType(AppGalleryTile), findsNothing);
    });

    testWidgets('Given an image read failure When the page renders Then the image error is shown', (tester) async {
      repository.imagesFailure = PeopleFailure(AppFailureReason.readPersonImages);
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.text("Could not read this person's images"), findsOneWidget);
      expect(find.text(const En().failureMessage(AppFailureReason.readPersonImages)), findsOneWidget);
      expect(find.text('Images unavailable · pinned'), findsOneWidget);
    });

    testWidgets('Given a loaded gallery When the sort changes Then the tiles reorder', (tester) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();
      expect(find.text('Sort: Name'), findsOneWidget);

      await tester.tap(find.text('Sort: Name'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oldest'));
      await tester.pumpAndSettle();

      expect(find.text('Sort: Oldest'), findsOneWidget);
      final first = tester.widgetList<AppGalleryTile>(find.byType(AppGalleryTile)).first;
      expect(first.key, const ValueKey('Fatal_Error_2020.face2.jpg'));
    });
  });

  group('loading', () {
    testWidgets('Given a person read failure When the page renders Then the error and retry are shown', (tester) async {
      repository.personFailure = PeopleFailure(AppFailureReason.readPerson);
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.text('Could not open this person'), findsOneWidget);
      expect(find.text(const En().failureMessage(AppFailureReason.readPerson)), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('Given a person that has not loaded When the page renders Then a spinner is shown', (tester) async {
      repository.loading = true;
      await tester.pumpWidget(widgetUnderTest);
      await tester.pump();

      expect(find.byType(PetalSpinner), findsOneWidget);
      expect(tester.widget<AppAvatar>(find.byType(AppAvatar)).empty, isTrue);
      expect(tester.widget<AppTextField>(find.byType(AppTextField)).enabled, isFalse);
      expect(tester.widget<AppButton>(find.byType(AppButton)).onPressed, isNull);
      expect(find.text('Person'), findsNothing);
    });
  });

  group('layout', () {
    testWidgets('Given a compact viewport When the page renders Then it does not overflow', (tester) async {
      tester.view.physicalSize = const Size(720, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(_nameText(tester), 'Alice');
      expect(find.byType(AppGalleryTile), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Given large text When the page renders Then the merge action grows without overflow', (tester) async {
      tester.view.physicalSize = const Size(720, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 4;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(tester.getSize(_mergeButton).height, greaterThan(AppSizes.controlTitleBar));
      final pinTop = tester.getTopLeft(
        find.byTooltip('Unpin person — allow regrouping to rebuild them automatically.'),
      );
      final mergeTop = tester.getTopLeft(_mergeButton);
      expect(pinTop.dy, closeTo(mergeTop.dy, 0.5));
      expect(tester.takeException(), isNull);
    });
  });
}

GoRouter _buildRouter() {
  return GoRouter(
    initialLocation: '/people/1',
    routes: [
      GoRoute(
        path: '/people',
        builder: (context, state) => const Scaffold(body: Text('People')),
        routes: [
          GoRoute(
            path: ':personId',
            builder: (context, state) => PersonPage(personId: int.parse(state.pathParameters['personId']!)),
            routes: [
              GoRoute(
                path: 'merge',
                builder: (context, state) => Scaffold(body: Text('Merge ${state.pathParameters['personId']}')),
              ),
              GoRoute(
                path: 'images/:imageId',
                builder: (context, state) => Scaffold(body: Text('Image ${state.pathParameters['imageId']}')),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

TextField _nameField(WidgetTester tester) => tester.widget<TextField>(find.byType(TextField));

String _nameText(WidgetTester tester) => _nameField(tester).controller!.text;

final Finder _mergeButton = find.ancestor(of: find.text('Merge…'), matching: find.byType(AppButton));

const _alice = PersonSummary(
  id: 1,
  name: 'Alice',
  isPinned: true,
  avatar: PersonAvatar(
    faceId: 1,
    relativePath: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
    box: ImageBox(x1: 0, y1: 0, x2: 100, y2: 100),
    imageWidth: 1200,
    imageHeight: 800,
  ),
);
