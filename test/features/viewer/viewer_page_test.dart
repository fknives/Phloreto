import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/viewer/viewer_page.dart';
import 'package:phloreto/features/viewer/widgets/viewer_face_row.dart';
import 'package:phloreto/features/viewer/widgets/viewer_sidebar.dart';
import 'package:phloreto/features/viewer/widgets/viewer_stage.dart';
import 'package:phloreto/platform/reveal_path.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:provider/provider.dart';

import '../../support/image_fakes.dart';
import '../../support/library_fakes.dart';
import '../../support/photos_fixtures.dart';
import '../../support/people_fakes.dart';
import '../../support/preferences_fakes.dart';

const _alice = PersonSummary(
  id: 1,
  name: 'Alice',
  isPinned: true,
  avatar: PersonAvatar(
    faceId: 99,
    relativePath: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
    box: ImageBox(x1: 0, y1: 0, x2: 100, y2: 100),
    imageWidth: 100,
    imageHeight: 100,
  ),
);
const _bob = PersonSummary(
  id: 2,
  name: 'Bob',
  isPinned: false,
  avatar: PersonAvatar(
    faceId: 98,
    relativePath: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
    box: ImageBox(x1: 0, y1: 0, x2: 100, y2: 100),
    imageWidth: 100,
    imageHeight: 100,
  ),
);

List<FaceDetails> _faces({bool withFaces = true}) {
  return withFaces
      ? const [
          FaceDetails(
            id: 10,
            imageRelativePath: 'Fatal_Error_2020.jpg',
            box: ImageBox(x1: 80, y1: 120, x2: 280, y2: 520),
            score: 0.99,
            person: _alice,
          ),
          FaceDetails(
            id: 11,
            imageRelativePath: 'Fatal_Error_2020.jpg',
            box: ImageBox(x1: 320, y1: 160, x2: 520, y2: 560),
            score: 0.95,
            person: _bob,
          ),
          FaceDetails(
            id: 12,
            imageRelativePath: 'Fatal_Error_2020.jpg',
            box: ImageBox(x1: 560, y1: 40, x2: 760, y2: 440),
            score: 0.9,
          ),
        ]
      : const [];
}

class _Calls {
  String? revealed;
}

String _location(GoRouter router) => router.routerDelegate.currentConfiguration.uri.toString();

GoRouter _buildRouter({required String location}) {
  return GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(
        path: '/photos',
        builder: (context, state) => const Scaffold(body: Text('Photos')),
      ),
      GoRoute(
        path: '/photos/:imageId',
        builder: (context, state) {
          final relativePath = state.pathParameters['imageId']!;
          return ViewerPage(key: ValueKey(relativePath), relativePath: relativePath);
        },
      ),
      GoRoute(
        path: '/people/:personId/images/:imageId',
        builder: (context, state) {
          final personId = int.parse(state.pathParameters['personId']!);
          final relativePath = state.pathParameters['imageId']!;
          final order = _orderFromName(state.uri.queryParameters['order']);
          return ViewerPage(
            key: ValueKey('person:$personId:$relativePath:${order.name}'),
            relativePath: relativePath,
            scope: PersonScope(personId, order: order),
          );
        },
      ),
      GoRoute(
        path: '/people',
        builder: (context, state) => const Scaffold(body: Text('People')),
      ),
      GoRoute(
        path: '/people/:personId',
        builder: (context, state) => Scaffold(body: Text('Person ${state.pathParameters['personId']}')),
      ),
      GoRoute(
        path: '/photos/:imageId/faces/:faceId/reassign',
        builder: (context, state) => Scaffold(body: Text('Reassign ${state.pathParameters['faceId']}')),
      ),
      GoRoute(
        path: '/photos/:imageId/faces/:faceId/new-person',
        builder: (context, state) => Scaffold(body: Text('New person ${state.pathParameters['faceId']}')),
      ),
    ],
  );
}

Future<void> _pushPersonImage(WidgetTester tester, GoRouter router, int personId, String relativePath) async {
  router.push('/people/$personId');
  await tester.pumpAndSettle();
  router.push('/people/$personId/images/${Uri.encodeComponent(relativePath)}');
  await tester.pumpAndSettle();
}

void main() {
  late FakeImageRepository images;
  late FakePeopleRepository people;
  late FakeLibraryRepository library;
  late FakePreferencesRepository preferences;
  late _Calls calls;
  late ImageResolver resolver;
  late GoRouter router;
  late Widget widgetUnderTest;

  Widget buildPage() {
    return MultiProvider(
      providers: [
        Provider<GetImageDetails>.value(value: GetImageDetails(library, people)),
        Provider<ImageRepository>.value(value: images),
        Provider<LibraryRepository>.value(value: library),
        Provider<PeopleRepository>.value(value: people),
        Provider<PreferencesRepository>.value(value: preferences),
        Provider<ImageResolver>.value(value: resolver),
        Provider<RevealPathAction>.value(value: (absolutePath) async => calls.revealed = absolutePath),
      ],
      child: MaterialApp.router(theme: AppTheme.dark, debugShowCheckedModeBanner: false, routerConfig: router),
    );
  }

  void useRoute({String location = '/photos/Fatal_Error_2020.jpg', bool detailsOpen = true}) {
    preferences.imageDetailsOpen = detailsOpen;
    router = _buildRouter(location: location);
    widgetUnderTest = buildPage();
    addTearDown(router.dispose);
  }

  setUp(() {
    final view = TestWidgetsFlutterBinding.instance.platformDispatcher.implicitView!;
    view.physicalSize = const Size(1280, 800);
    view.devicePixelRatio = 1;
    addTearDown(view.reset);

    images = FakeImageRepository(faces: _faces());
    people = FakePeopleRepository(personImages: photosSnapshot.images);
    library = FakeLibraryRepository(snapshot: photosSnapshot);
    preferences = FakePreferencesRepository();
    calls = _Calls();
    resolver = const FakeImageResolver();
    useRoute();
    addTearDown(images.dispose);
    addTearDown(people.dispose);
    addTearDown(library.dispose);
  });

  testWidgets('Given a loaded image with details When the page renders Then metadata, boxes and face rows are shown', (
    tester,
  ) async {
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    expect(find.text('Fatal_Error_2020.jpg'), findsNWidgets(2));
    expect(find.text('Modified'), findsOneWidget);
    expect(find.text('1.4 KB'), findsOneWidget);
    expect(find.text('800 × 1200'), findsOneWidget);
    expect(find.text('Faces'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.byType(AppFaceBox), findsNothing);
    expect(find.text('Alice'), findsOneWidget);
    expect(find.text('Unassigned'), findsOneWidget);

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await gesture.moveTo(tester.getCenter(find.byKey(const ValueKey(10))));
    await tester.pump();
    expect(find.byType(AppFaceBox), findsOneWidget);
    expect(tester.widget<AppFaceBox>(find.byType(AppFaceBox)).label, 'Alice');
    expect(find.text('Alice'), findsNWidgets(2));
    expect(find.text('Unassigned'), findsOneWidget);

    await gesture.moveTo(const Offset(2, 2));
    await tester.pump();
    expect(find.byType(AppFaceBox), findsNothing);

    await tester.tap(find.text('Reveal in file manager'));
    await tester.pump();
    expect(calls.revealed, 'test/fixtures/Fatal_Error_2020.jpg');
  });

  testWidgets('Given a face row When it is hovered Then the matching face box is highlighted', (tester) async {
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);

    await gesture.moveTo(tester.getCenter(find.byKey(const ValueKey(10))));
    await tester.pump();

    final aliceBox = tester.widget<AppFaceBox>(find.byType(AppFaceBox));
    expect(aliceBox.label, 'Alice');
    expect(aliceBox.highlighted, isTrue);
    expect(tester.widget<ViewerFaceRow>(find.byKey(const ValueKey(10))).highlighted, isTrue);

    await gesture.moveTo(tester.getCenter(find.byKey(const ValueKey(11))));
    await tester.pump();

    final bobBox = tester.widget<AppFaceBox>(find.byType(AppFaceBox));
    expect(bobBox.label, 'Bob');
    expect(tester.widget<ViewerFaceRow>(find.byKey(const ValueKey(11))).highlighted, isTrue);
    expect(tester.widget<ViewerFaceRow>(find.byKey(const ValueKey(10))).highlighted, isFalse);

    await gesture.moveTo(const Offset(2, 2));
    await tester.pump();
    expect(find.byType(AppFaceBox), findsNothing);
  });

  testWidgets('Given an unassigned face row When it is hovered Then its face box is shown', (tester) async {
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);

    await gesture.moveTo(tester.getCenter(find.byKey(const ValueKey(12))));
    await tester.pump();

    expect(tester.widget<AppFaceBox>(find.byType(AppFaceBox)).label, 'Unassigned');
    expect(tester.widget<ViewerFaceRow>(find.byKey(const ValueKey(12))).highlighted, isTrue);
  });

  testWidgets('Given an unassigned face When its assign button is focused Then its face box is highlighted', (
    tester,
  ) async {
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    final plusIcon = find.descendant(of: find.byTooltip('Assign this face to a person'), matching: find.byType(Icon));
    Focus.of(tester.element(plusIcon)).requestFocus();
    await tester.pumpAndSettle();

    expect(tester.widget<AppFaceBox>(find.byType(AppFaceBox)).label, 'Unassigned');
    expect(tester.widget<ViewerFaceRow>(find.byKey(const ValueKey(12))).highlighted, isTrue);

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(find.byType(AppFaceBox), findsNothing);
    expect(tester.widget<ViewerFaceRow>(find.byKey(const ValueKey(12))).highlighted, isFalse);
  });

  testWidgets('Given a face menu button When it is focused Then that face box is highlighted', (tester) async {
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    final menuIcon = find.descendant(of: find.byTooltip('Face actions').first, matching: find.byType(Icon));
    Focus.of(tester.element(menuIcon)).requestFocus();
    await tester.pumpAndSettle();

    expect(tester.widget<AppFaceBox>(find.byType(AppFaceBox)).label, 'Alice');
    expect(tester.widget<ViewerFaceRow>(find.byKey(const ValueKey(10))).highlighted, isTrue);
    expect(tester.widget<ViewerFaceRow>(find.byKey(const ValueKey(11))).highlighted, isFalse);
  });

  testWidgets('Given a later face row When focus moves to an earlier action Then the earlier face is highlighted', (
    tester,
  ) async {
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    // Focus the second row's body, then move up to the first row's action.
    final secondRow = tester.widget<InkWell>(
      find.descendant(of: find.byKey(const ValueKey(11)), matching: find.byType(InkWell)).first,
    );
    secondRow.focusNode!.requestFocus();
    await tester.pumpAndSettle();
    expect(tester.widget<ViewerFaceRow>(find.byKey(const ValueKey(11))).highlighted, isTrue);

    final firstMenu = find.descendant(of: find.byTooltip('Face actions').first, matching: find.byType(Icon));
    Focus.of(tester.element(firstMenu)).requestFocus();
    await tester.pumpAndSettle();

    expect(tester.widget<AppFaceBox>(find.byType(AppFaceBox)).label, 'Alice');
    expect(tester.widget<ViewerFaceRow>(find.byKey(const ValueKey(10))).highlighted, isTrue);
    expect(tester.widget<ViewerFaceRow>(find.byKey(const ValueKey(11))).highlighted, isFalse);
  });

  testWidgets(
    'Given a later face is highlighted When an earlier face is focused Then the earlier face owns the highlight',
    (tester) async {
      images.result = const Ok([
        FaceDetails(
          id: 20,
          imageRelativePath: 'Fatal_Error_2020.jpg',
          box: ImageBox(x1: 80, y1: 120, x2: 280, y2: 520),
          score: 0.99,
        ),
        FaceDetails(
          id: 21,
          imageRelativePath: 'Fatal_Error_2020.jpg',
          box: ImageBox(x1: 320, y1: 160, x2: 520, y2: 560),
          score: 0.95,
        ),
      ]);
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      final plusButtons = find.byTooltip('Assign this face to a person');
      expect(plusButtons, findsNWidgets(2));

      final secondIcon = find.descendant(of: plusButtons.at(1), matching: find.byType(Icon));
      Focus.of(tester.element(secondIcon)).requestFocus();
      await tester.pumpAndSettle();
      expect(tester.widget<ViewerFaceRow>(find.byKey(const ValueKey(20))).highlighted, isFalse);
      expect(tester.widget<ViewerFaceRow>(find.byKey(const ValueKey(21))).highlighted, isTrue);

      // Moving backwards delivers row 20's enter before row 21's leave.
      final firstIcon = find.descendant(of: plusButtons.at(0), matching: find.byType(Icon));
      Focus.of(tester.element(firstIcon)).requestFocus();
      await tester.pumpAndSettle();

      expect(tester.widget<ViewerFaceRow>(find.byKey(const ValueKey(20))).highlighted, isTrue);
      expect(tester.widget<ViewerFaceRow>(find.byKey(const ValueKey(21))).highlighted, isFalse);
      expect(tester.widget<AppFaceBox>(find.byType(AppFaceBox)).label, 'Unassigned');
    },
  );

  testWidgets('Given a face box in the image When it is hovered Then the matching row is highlighted', (tester) async {
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);

    await gesture.moveTo(tester.getCenter(find.byKey(const ValueKey('viewer-face-hit-10'))));
    await tester.pump();

    expect(tester.widget<AppFaceBox>(find.byType(AppFaceBox)).label, 'Alice');
    expect(tester.widget<ViewerFaceRow>(find.byKey(const ValueKey(10))).highlighted, isTrue);

    await gesture.moveTo(tester.getCenter(find.byKey(const ValueKey('viewer-face-hit-11'))));
    await tester.pump();

    expect(tester.widget<AppFaceBox>(find.byType(AppFaceBox)).label, 'Bob');
    expect(tester.widget<ViewerFaceRow>(find.byKey(const ValueKey(11))).highlighted, isTrue);
    expect(tester.widget<ViewerFaceRow>(find.byKey(const ValueKey(10))).highlighted, isFalse);

    await gesture.moveTo(const Offset(2, 2));
    await tester.pump();

    expect(find.byType(AppFaceBox), findsNothing);
    expect(tester.widget<ViewerFaceRow>(find.byKey(const ValueKey(11))).highlighted, isFalse);
  });

  testWidgets('Given an assigned face in the image When it is tapped Then the person route opens immediately', (
    tester,
  ) async {
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('viewer-face-hit-10')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Person 1'), findsOneWidget);
  });

  testWidgets('Given an unassigned face in the image When it is tapped Then the viewer stays on the image', (
    tester,
  ) async {
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('viewer-face-hit-12')));
    await tester.pumpAndSettle();

    expect(_location(router), '/photos/Fatal_Error_2020.jpg');
  });

  testWidgets('Given a face in the image When it is dragged Then the image pans instead of opening the person', (
    tester,
  ) async {
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('viewer-face-hit-10'))));
    await gesture.moveBy(const Offset(80, 0));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.text('Person 1'), findsNothing);
    expect(_location(router), '/photos/Fatal_Error_2020.jpg');
  });

  testWidgets(
    'Given the viewer image When a pinch gesture is used Then the image zooms and the zoom-out control appears',
    (tester) async {
      useRoute(detailsOpen: false);
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();
      final viewer = tester.widget<InteractiveViewer>(find.byType(InteractiveViewer));
      final controller = viewer.transformationController!;
      expect(controller.value.getMaxScaleOnAxis(), closeTo(1, 0.001));

      final center = tester.getCenter(find.byType(InteractiveViewer));
      final first = await tester.startGesture(center - const Offset(40, 0), pointer: 1);
      final second = await tester.startGesture(center + const Offset(40, 0), pointer: 2);
      await first.moveBy(const Offset(-60, 0));
      await second.moveBy(const Offset(60, 0));
      await tester.pump();
      await first.up();
      await second.up();
      await tester.pumpAndSettle();
      expect(controller.value.getMaxScaleOnAxis(), greaterThan(1));
      expect(find.byTooltip('Zoom out'), findsOneWidget);

      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(center);
      await tester.pumpAndSettle();
      expect(controller.value.getMaxScaleOnAxis(), closeTo(1, 0.001));
      expect(find.byTooltip('Zoom in'), findsOneWidget);
    },
  );

  testWidgets('Given the viewer image When the zoom button is tapped Then it steps in and back out', (tester) async {
    useRoute(detailsOpen: false);
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();
    final controller = tester.widget<InteractiveViewer>(find.byType(InteractiveViewer)).transformationController!;

    expect(find.byTooltip('Zoom in'), findsOneWidget);
    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pump();

    expect(controller.value.getMaxScaleOnAxis(), closeTo(AppViewerMetrics.zoomStep, 0.001));
    expect(find.byTooltip('Zoom out'), findsOneWidget);

    await tester.tap(find.byTooltip('Zoom out'));
    await tester.pump();

    expect(controller.value.getMaxScaleOnAxis(), closeTo(1, 0.001));
    expect(find.byTooltip('Zoom in'), findsOneWidget);
  });

  testWidgets('Given a larger zoom When the zoom-out button is tapped Then the image returns to 1x', (tester) async {
    useRoute(detailsOpen: false);
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();
    final controller = tester.widget<InteractiveViewer>(find.byType(InteractiveViewer)).transformationController!;

    controller.value = Matrix4.diagonal3Values(3, 3, 1);
    await tester.pump();
    expect(find.byTooltip('Zoom out'), findsOneWidget);

    await tester.tap(find.byTooltip('Zoom out'));
    await tester.pump();

    expect(controller.value.getMaxScaleOnAxis(), closeTo(1, 0.001));
    expect(find.byTooltip('Zoom in'), findsOneWidget);
  });

  testWidgets('Given the viewer image When it is double-clicked Then zoom toggles in and out', (tester) async {
    useRoute(detailsOpen: false);
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();
    final controller = tester.widget<InteractiveViewer>(find.byType(InteractiveViewer)).transformationController!;
    final center = tester.getCenter(find.byType(InteractiveViewer));

    Future<void> doubleTap() async {
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(center);
      await tester.pumpAndSettle();
    }

    await doubleTap();
    expect(controller.value.getMaxScaleOnAxis(), closeTo(AppViewerMetrics.zoomStep, 0.001));
    expect(find.byTooltip('Zoom out'), findsOneWidget);

    await doubleTap();
    expect(controller.value.getMaxScaleOnAxis(), closeTo(1, 0.001));
    expect(find.byTooltip('Zoom in'), findsOneWidget);
  });

  testWidgets(
    'Given the viewer is open When keyboard shortcuts are used Then navigation, details and close follow them',
    (tester) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();
      expect(_location(router), '/photos/Fatal_Error_2020.jpg');

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(_location(router), '/photos/A_Dal_2019_Fatal_Error_2019-02-16.jpg');

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(_location(router), '/photos/Fatal_Error_2020.jpg');

      expect(find.text('Faces'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyI);
      await tester.pumpAndSettle();
      expect(find.text('Faces'), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyI);
      await tester.pumpAndSettle();
      expect(find.text('Faces'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(_location(router), '/photos');
      expect(find.text('Photos'), findsOneWidget);
    },
  );

  testWidgets('Given the viewer is open When previous and next are tapped Then they follow manifest order', (
    tester,
  ) async {
    useRoute(detailsOpen: false);
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Previous image'));
    await tester.pumpAndSettle();
    expect(_location(router), '/photos/A_Dal_2019_Fatal_Error_2019-02-16.jpg');
    expect(find.text('Faces'), findsNothing);

    await tester.tap(find.byTooltip('Next image'));
    await tester.pumpAndSettle();
    expect(_location(router), '/photos/Fatal_Error_2020.jpg');
    expect(find.text('Faces'), findsNothing);
  });

  testWidgets('Given closed details When opened and next is tapped Then the next viewer keeps them open', (
    tester,
  ) async {
    useRoute(detailsOpen: false);
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    expect(find.text('Faces'), findsNothing);
    await tester.tap(find.byTooltip('Show details'));
    await tester.pumpAndSettle();
    expect(find.text('Faces'), findsOneWidget);

    await tester.tap(find.byTooltip('Next image'));
    await tester.pumpAndSettle();

    expect(_location(router), '/photos/Fatal_Error_es_Beck_Zoli.jpg');
    expect(find.text('Faces'), findsOneWidget);
    expect(preferences.imageDetailsOpen, isTrue);
  });

  testWidgets('Given a face action menu When Set as avatar is tapped Then the person avatar is updated', (
    tester,
  ) async {
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Face actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set as avatar'));
    await tester.pumpAndSettle();

    expect(people.setAvatarCalls, [(1, 10)]);
    expect(_location(router), '/photos/Fatal_Error_2020.jpg');
  });

  testWidgets('Given a face action menu When Reassign face is tapped Then the reassign route opens', (tester) async {
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Face actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reassign face…'));
    await tester.pumpAndSettle();

    expect(find.text('Reassign 10'), findsOneWidget);
  });

  testWidgets('Given a face row When it is right-clicked Then the face menu opens', (tester) async {
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey(10)), buttons: kSecondaryButton);
    await tester.pumpAndSettle();

    expect(find.text('Reassign face…'), findsOneWidget);
  });

  testWidgets('Given a face action menu When See person images is tapped Then the person route opens', (tester) async {
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Face actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('See person images'));
    await tester.pumpAndSettle();

    expect(find.text('Person 1'), findsOneWidget);
  });

  testWidgets('Given a person image When another face is tapped Then the target person route replaces the branch', (
    tester,
  ) async {
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();
    await _pushPersonImage(tester, router, 1, 'Fatal_Error_2020.jpg');

    await tester.tap(find.byKey(const ValueKey('viewer-face-hit-11')));
    await tester.pumpAndSettle();

    expect(find.text('Person 2'), findsOneWidget);
    expect(find.text('Person 1'), findsNothing);
    expect(_location(router), '/people/2');
    expect(router.canPop(), isFalse);
  });

  testWidgets(
    'Given a person image opened from People When another face is tapped Then the target person route replaces the branch',
    (tester) async {
      useRoute(location: '/people', detailsOpen: false);
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();
      await _pushPersonImage(tester, router, 1, 'Fatal_Error_2020.jpg');

      await tester.tap(find.byKey(const ValueKey('viewer-face-hit-11')));
      await tester.pumpAndSettle();

      expect(find.text('Person 2'), findsOneWidget);
      expect(find.text('Person 1'), findsNothing);
      expect(_location(router), '/people/2');
      expect(router.canPop(), isFalse);
    },
  );

  testWidgets(
    'Given nested person branches When another face is tapped Then the branches collapse to the target person',
    (tester) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();
      await _pushPersonImage(tester, router, 1, 'Fatal_Error_2020.jpg');
      await _pushPersonImage(tester, router, 3, 'Fatal_Error_2020.jpg');

      await tester.tap(find.byKey(const ValueKey('viewer-face-hit-11')));
      await tester.pumpAndSettle();

      expect(find.text('Person 2'), findsOneWidget);
      expect(find.text('Person 1'), findsNothing);
      expect(find.text('Person 3'), findsNothing);
      expect(_location(router), '/people/2');
      expect(router.canPop(), isFalse);
    },
  );

  testWidgets('Given nested person branches When an outer person face is tapped Then only that person remains', (
    tester,
  ) async {
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();
    await _pushPersonImage(tester, router, 1, 'Fatal_Error_2020.jpg');
    await _pushPersonImage(tester, router, 3, 'Fatal_Error_2020.jpg');

    await tester.tap(find.byKey(const ValueKey('viewer-face-hit-10')));
    await tester.pumpAndSettle();

    expect(find.text('Person 1'), findsOneWidget);
    expect(find.text('Person 3'), findsNothing);
    expect(_location(router), '/people/1');
    expect(router.canPop(), isFalse);
  });

  testWidgets('Given a library image When a face is tapped Then the person opens over the viewer and can pop back', (
    tester,
  ) async {
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('viewer-face-hit-11')));
    await tester.pumpAndSettle();

    expect(find.text('Person 2'), findsOneWidget);
    expect(router.canPop(), isTrue);

    router.pop();
    await tester.pumpAndSettle();

    expect(find.byType(ViewerPage), findsOneWidget);
    expect(find.text('Person 2'), findsNothing);
  });

  testWidgets('Given a person image When the same person face is tapped Then the person page opens and can pop back', (
    tester,
  ) async {
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();
    await _pushPersonImage(tester, router, 1, 'Fatal_Error_2020.jpg');

    await tester.tap(find.byKey(const ValueKey('viewer-face-hit-10')));
    await tester.pumpAndSettle();

    expect(find.text('Person 1'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();

    expect(find.byType(ViewerPage), findsOneWidget);
    expect(find.text('Person 1'), findsNothing);
  });

  testWidgets('Given an unassigned face When its assign action is tapped Then the assign screen opens', (tester) async {
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Assign this face to a person'));
    await tester.pumpAndSettle();

    expect(find.text('Reassign 12'), findsOneWidget);
  });

  testWidgets('Given an unassigned face box When it is tapped Then the assign screen opens', (tester) async {
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('viewer-face-hit-12')));
    await tester.pumpAndSettle();

    expect(find.text('Reassign 12'), findsOneWidget);
  });

  testWidgets(
    'Given a person-scoped image When previous is tapped and Escape is pressed Then it navigates within the person and returns',
    (tester) async {
      useRoute(location: '/people/1/images/Fatal_Error_2020.jpg', detailsOpen: false);
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(_location(router), '/people/1/images/Fatal_Error_2020.jpg');
      await tester.tap(find.byTooltip('Previous image'));
      await tester.pumpAndSettle();
      expect(_location(router), '/people/1/images/Fatal_Error_2020.face2.jpg');

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Person 1'), findsOneWidget);
    },
  );

  testWidgets('Given a person-scoped newest order When navigating Then the order survives without a details query', (
    tester,
  ) async {
    useRoute(location: '/people/1/images/Fatal_Error_2020.jpg?order=newest', detailsOpen: false);
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Previous image'));
    await tester.pumpAndSettle();
    expect(_location(router), '/people/1/images/A_Dal_2019_Fatal_Error_2019-02-16.jpg?order=newest');
    expect(_location(router), isNot(contains('details=1')));

    await tester.tap(find.byTooltip('Next image'));
    await tester.pumpAndSettle();
    expect(_location(router), '/people/1/images/Fatal_Error_2020.jpg?order=newest');
    expect(_location(router), isNot(contains('details=1')));
    expect(find.text('Faces'), findsNothing);
  });

  testWidgets('Given an expanded viewer When the page renders Then the sidebar fills the body height', (tester) async {
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    final sidebar = tester.getRect(find.byType(ViewerSidebar));
    expect(sidebar.top, closeTo(AppSizes.titleBarHeight + 1, 0.5));
    expect(sidebar.bottom, closeTo(tester.view.physicalSize.height, 0.5));
    expect(tester.getTopLeft(find.text('Modified')).dy, lessThan(120));
    expect(tester.getTopLeft(find.text('Modified')).dy, greaterThan(sidebar.top));
  });

  testWidgets('Given the viewer at compact width When resized Then details stay explicit', (tester) async {
    tester.view.physicalSize = const Size(720, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    useRoute(detailsOpen: false);
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    expect(find.text('Faces'), findsNothing);
    expect(find.byTooltip('Show details'), findsOneWidget);

    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpAndSettle();
    expect(find.text('Faces'), findsNothing);
    expect(find.byTooltip('Show details'), findsOneWidget);

    await tester.tap(find.byTooltip('Show details'));
    await tester.pumpAndSettle();
    expect(find.text('Faces'), findsOneWidget);

    tester.view.physicalSize = const Size(720, 900);
    await tester.pumpAndSettle();
    expect(find.text('Faces'), findsOneWidget);
    expect(find.byTooltip('Hide details'), findsOneWidget);
  });

  testWidgets('Given expanded details When hidden and shown Then the face panel follows', (tester) async {
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    expect(find.text('Faces'), findsOneWidget);
    expect(find.byTooltip('Hide details'), findsOneWidget);

    await tester.tap(find.byTooltip('Hide details'));
    await tester.pumpAndSettle();
    expect(find.text('Faces'), findsNothing);
    expect(find.byTooltip('Show details'), findsOneWidget);

    await tester.tap(find.byTooltip('Show details'));
    await tester.pumpAndSettle();
    expect(find.text('Faces'), findsOneWidget);
    expect(find.byTooltip('Hide details'), findsOneWidget);
  });

  testWidgets('Given a compact viewer When details are toggled Then the overlay opens and Escape closes the viewer', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(720, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    useRoute(detailsOpen: false);
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    expect(find.text('Faces'), findsNothing);
    await tester.tap(find.byTooltip('Show details'));
    await tester.pumpAndSettle();
    expect(find.text('Faces'), findsOneWidget);
    expect(find.byTooltip('Hide details'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyI);
    await tester.pumpAndSettle();
    expect(find.text('Faces'), findsNothing);
    expect(find.byTooltip('Show details'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(_location(router), '/photos');
  });

  testWidgets('Given compact open details When the scrim is tapped Then details close and the preference follows', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(720, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    useRoute(detailsOpen: false);
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Show details'));
    await tester.pumpAndSettle();
    expect(find.text('Faces'), findsOneWidget);
    expect(preferences.imageDetailsOpen, isTrue);

    final stage = tester.getRect(find.byType(ViewerStage));
    await tester.tapAt(Offset(stage.left + 20, stage.center.dy));
    await tester.pumpAndSettle();

    expect(find.text('Faces'), findsNothing);
    expect(find.byTooltip('Show details'), findsOneWidget);
    expect(preferences.imageDetailsOpen, isFalse);
  });

  testWidgets('Given the 720×480 viewport When details open Then it does not overflow', (tester) async {
    tester.view.physicalSize = const Size(720, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    useRoute(detailsOpen: false);
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Show details'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Faces'), findsOneWidget);
  });

  testWidgets('Given an image with no faces When details open Then the empty face state is shown', (tester) async {
    images.result = const Ok(<FaceDetails>[]);
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    expect(find.text('No faces in this image.'), findsOneWidget);
    expect(find.byType(AppFaceBox), findsNothing);
    expect(tester.getSize(find.byType(AppInlineMessage)).height, 0);
  });

  testWidgets('Given faces that have not loaded When details are open Then the loading-faces row is shown', (
    tester,
  ) async {
    images.never = true;

    await tester.pumpWidget(widgetUnderTest);
    await tester.pump();

    expect(find.text('Loading faces…'), findsOneWidget);
  });

  testWidgets('Given a broken image provider When the page renders Then the broken-image state is shown', (
    tester,
  ) async {
    resolver = const FakeImageResolver.fixed(AssetImage('missing-image.png'));
    widgetUnderTest = buildPage();

    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    expect(find.text('Could not load this image'), findsOneWidget);
  });

  testWidgets('Given a missing image When the library updates and retry is tapped Then the image reloads', (
    tester,
  ) async {
    library.emit(emptyPhotosSnapshot);
    await tester.pumpWidget(widgetUnderTest);
    await tester.pumpAndSettle();

    expect(find.text('Could not open this image'), findsOneWidget);

    library.emit(photosSnapshot);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Faces'), findsOneWidget);
    expect(find.text('Alice'), findsOneWidget);
  });
}

ImageOrder _orderFromName(String? name) {
  for (final order in ImageOrder.values) {
    if (order.name == name) return order;
  }
  return ImageOrder.name;
}
