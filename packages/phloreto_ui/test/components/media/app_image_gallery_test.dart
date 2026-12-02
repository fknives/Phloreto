import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('Given gallery items When the gallery is built Then it renders tiles, decorators and taps', (
    tester,
  ) async {
    final taps = <int>[];
    await _pumpGallery(
      tester,
      count: 2,
      onTap: taps.add,
      decorator: (context, index) => index == 0 ? const Text('tag') : null,
      toneOf: (index) => index == 0 ? AppGalleryImageTone.danger : AppGalleryImageTone.neutral,
    );

    expect(find.byType(AppGalleryTile), findsNWidgets(2));
    expect(find.text('tag'), findsOneWidget);

    await tester.tapAt(tester.getCenter(find.text('tag')));
    await tester.pump();
    expect(taps, [0]);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a viewport width When the gallery is built Then it uses the responsive column count', (
    tester,
  ) async {
    await _pumpGallery(tester, count: 4);
    final wideFirst = tester.getTopLeft(find.byKey(const ValueKey(0)));
    final wideSecond = tester.getTopLeft(find.byKey(const ValueKey(1)));
    expect(wideSecond.dy, wideFirst.dy);

    await _pumpGallery(tester, count: 4, size: const Size(720, 900));
    final compactFirst = tester.getTopLeft(find.byKey(const ValueKey(0)));
    final compactSecond = tester.getTopLeft(find.byKey(const ValueKey(1)));
    expect(compactSecond.dy, greaterThan(compactFirst.dy));

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given no images When the gallery is built Then it shows the empty state and header', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(
          body: AppImageGallery<int>(
            images: [],
            imageOf: _missingImage,
            aspectRatioOf: _squareAspect,
            header: Text('Header'),
            empty: Text('Nothing here'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Header'), findsOneWidget);
    expect(find.text('Nothing here'), findsOneWidget);
    expect(find.byType(AppGalleryTile), findsNothing);

    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a gallery under the dark theme When rendered Then the dark grid is captured', (tester) async {
    await _pumpGolden(
      tester,
      theme: AppTheme.dark,
      child: _galleryScene(theme: AppTheme.dark),
    );

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_image_gallery_grid_dark.png'));
  });

  testWidgets('Given a gallery under the light theme When rendered Then the light grid is captured', (tester) async {
    await _pumpGolden(
      tester,
      theme: AppTheme.light,
      child: _galleryScene(theme: AppTheme.light),
    );

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_image_gallery_grid_light.png'));
  });

  testWidgets('Given an empty gallery When rendered Then the empty scene is captured', (tester) async {
    await _pumpGolden(
      tester,
      theme: AppTheme.dark,
      child: const AppImageGallery<int>(
        images: [],
        imageOf: _missingImage,
        aspectRatioOf: _squareAspect,
        header: Text('Library'),
        empty: Center(child: Text('No photos yet')),
      ),
      viewport: const Size(900, 480),
    );

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_image_gallery_empty_dark.png'));
  });
}

final _images = [
  MemoryImage(
    base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mN4EJX7HwAGbAKneVgWEwAAAABJRU5ErkJggg=='),
  ),
  MemoryImage(
    base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mOw63P8DwAEKAINbsSykwAAAABJRU5ErkJggg=='),
  ),
  MemoryImage(
    base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mOwbvr2HwAFYgKzQLzFTwAAAABJRU5ErkJggg=='),
  ),
  MemoryImage(
    base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP4Oo/7PwAGyAKe4yFCTgAAAABJRU5ErkJggg=='),
  ),
  MemoryImage(
    base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mPojvn2HwAGMALdiUGclAAAAABJRU5ErkJggg=='),
  ),
  MemoryImage(
    base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mMQ2bHsPwAEyAJy9SQ3MgAAAABJRU5ErkJggg=='),
  ),
];

MemoryImage _missingImage(int _) => _images.first;

double _squareAspect(int _) => 1;

const _goldenKey = ValueKey('app-image-gallery-golden');
const _goldenViewport = Size(900, 600);

Future<void> _pumpGolden(
  WidgetTester tester, {
  required ThemeData theme,
  required Widget child,
  Size viewport = _goldenViewport,
}) async {
  tester.view.physicalSize = viewport;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: _goldenScene(theme: theme, child: child),
    ),
  );
  await tester.pumpAndSettle();
  await _precacheImages(tester);
}

Future<void> _precacheImages(WidgetTester tester) async {
  final context = tester.element(find.byKey(_goldenKey));
  final providers = tester.widgetList<Image>(find.byType(Image)).map((image) => image.image).toSet();
  await tester.runAsync(() async {
    for (final provider in providers) {
      await precacheImage(provider, context, onError: (_, _) {});
    }
  });
  await tester.pumpAndSettle();
}

Widget _goldenScene({required ThemeData theme, required Widget child}) {
  return RepaintBoundary(
    key: _goldenKey,
    child: ColoredBox(
      color: theme.extension<AppColors>()!.background,
      child: Material(type: MaterialType.transparency, child: child),
    ),
  );
}

Widget _galleryScene({required ThemeData theme}) {
  return AppImageGallery<int>(
    images: const [0, 1, 2, 3, 4, 5],
    imageOf: (index) => _images[index],
    aspectRatioOf: (index) => _aspects[index],
    semanticLabelOf: (index) => 'image $index',
    actionSemanticLabelOf: (index) => 'Open image $index',
    onTap: (_) {},
    toneOf: (index) => switch (index) {
      1 => AppGalleryImageTone.muted,
      4 => AppGalleryImageTone.danger,
      _ => AppGalleryImageTone.neutral,
    },
    mutedOf: (index) => index == 1,
    header: Text('Library', style: theme.textTheme.headlineSmall),
    decorator: (context, index) => Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: AppBadge(label: index == 4 ? 'Delete' : '${index + 2}'),
      ),
    ),
  );
}

const _aspects = [1.5, 1.0, 0.75, 1.33, 1.6, 0.8];

Future<void> _pumpGallery(
  WidgetTester tester, {
  required int count,
  Size size = const Size(1280, 800),
  ValueChanged<int>? onTap,
  Widget? Function(BuildContext, int)? decorator,
  AppGalleryImageTone Function(int)? toneOf,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: AppImageGallery<int>(
          images: List.generate(count, (index) => index),
          imageOf: (index) => _images[index % _images.length],
          aspectRatioOf: (index) => _aspects[index % _aspects.length],
          semanticLabelOf: (index) => 'image $index',
          keyOf: (index) => ValueKey(index),
          onTap: onTap,
          decorator: decorator,
          toneOf: toneOf,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
