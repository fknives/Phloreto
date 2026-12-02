import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/photos/photos_page.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:provider/provider.dart';

import '../../support/image_fakes.dart';
import '../../support/library_fakes.dart';
import '../../support/photos_fixtures.dart';

void main() {
  late FakeLibraryRepository repository;
  late GoRouter router;
  late Widget widgetUnderTest;

  Widget buildPage() {
    return MultiProvider(
      providers: [
        Provider<LibraryRepository>.value(value: repository),
        Provider<ImageResolver>.value(value: const FakeImageResolver()),
      ],
      child: MaterialApp.router(theme: AppTheme.dark, debugShowCheckedModeBanner: false, routerConfig: router),
    );
  }

  setUp(() {
    repository = FakeLibraryRepository(snapshot: photosSnapshot);
    router = _buildRouter();
    widgetUnderTest = buildPage();
    addTearDown(repository.dispose);
    addTearDown(router.dispose);
  });

  group('sort', () {
    testWidgets('Given the loaded photos When the sort changes Then the selected sort is shown', (tester) async {
      _setViewport(tester, const Size(1280, 800));
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();
      expect(find.text('Sort: Newest'), findsOneWidget);

      await tester.tap(find.text('Sort: Newest'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Name'));
      await tester.pumpAndSettle();

      expect(find.text('Sort: Name'), findsOneWidget);
    });

    testWidgets('Given the loaded photos When the sort menu opens from the keyboard Then the first item is focused', (
      tester,
    ) async {
      _setViewport(tester, const Size(1280, 800));
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      final button = tester.widget<TextButton>(find.widgetWithText(TextButton, 'Sort: Newest'));
      button.focusNode!.requestFocus();
      await tester.pump();
      expect(button.focusNode!.hasPrimaryFocus, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      final firstItem = tester.widget<MenuItemButton>(find.widgetWithText(MenuItemButton, 'Newest'));
      expect(firstItem.focusNode?.hasPrimaryFocus, isTrue);
    });
  });

  group('layout', () {
    testWidgets('Given a 720 viewport When the page renders Then the grid has one column', (tester) async {
      _setViewport(tester, const Size(720, 800));
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      final first = tester.getTopLeft(find.byType(AppGalleryTile).at(0));
      final second = tester.getTopLeft(find.byType(AppGalleryTile).at(1));
      expect(second.dx, first.dx);
    });

    testWidgets('Given a 1024 viewport When the page renders Then the grid has two columns', (tester) async {
      _setViewport(tester, const Size(1024, 800));
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      final first = tester.getTopLeft(find.byType(AppGalleryTile).at(0));
      final second = tester.getTopLeft(find.byType(AppGalleryTile).at(1));
      expect(second.dx, isNot(first.dx));
    });
  });

  group('content', () {
    testWidgets('Given an empty library When the page renders Then the empty state is shown', (tester) async {
      repository.emit(emptyPhotosSnapshot);
      _setViewport(tester, const Size(1280, 800));
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.text('No photos here'), findsOneWidget);
      expect(find.textContaining('0 files'), findsOneWidget);
      expect(find.byType(AppGalleryTile), findsNothing);
    });

    testWidgets('Given the loaded photos When Sync is tapped Then the sync route opens', (tester) async {
      _setViewport(tester, const Size(1280, 800));
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sync'));
      await tester.pumpAndSettle();

      expect(find.text('sync page'), findsOneWidget);
    });

    testWidgets('Given an all-processed library When the page renders Then the all-processed subtitle is shown', (
      tester,
    ) async {
      final processed = photosSnapshot.copyWith(
        images: [
          for (final image in photosSnapshot.images)
            if (image.outcome is ImageProcessed) image,
        ],
        pendingScanPaths: const [],
        missingCount: 0,
      );
      repository.emit(processed);
      _setViewport(tester, const Size(1280, 800));
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.textContaining('all processed'), findsOneWidget);
    });
  });

  group('loading', () {
    testWidgets('Given no library snapshot When the page renders Then a spinner is shown', (tester) async {
      repository.emit(null);
      await tester.pumpWidget(widgetUnderTest);
      await tester.pump();

      expect(find.byType(PetalSpinner), findsOneWidget);
    });
  });

  group('navigation', () {
    testWidgets('Given the loaded photos When a tile is tapped Then the viewer route opens', (tester) async {
      _setViewport(tester, const Size(1280, 800));
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(AppGalleryTile).first);
      await tester.pumpAndSettle();

      expect(find.text('viewer:A_Dal_2019_Fatal_Error_2019-02-16.jpg'), findsOneWidget);
    });
  });
}

GoRouter _buildRouter() {
  return GoRouter(
    initialLocation: '/photos',
    routes: [
      GoRoute(
        path: '/sync',
        builder: (context, state) => const Scaffold(body: Text('sync page')),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) => const Scaffold(body: Center(child: Text('host'))),
        routes: [
          GoRoute(
            path: 'photos',
            builder: (context, state) => const PhotosPage(),
            routes: [
              GoRoute(
                path: ':imageId',
                builder: (context, state) => Scaffold(body: Text('viewer:${state.pathParameters['imageId']}')),
              ),
            ],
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
