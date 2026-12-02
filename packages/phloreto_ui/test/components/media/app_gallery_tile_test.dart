import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../helpers.dart';

final _red = MemoryImage(
  base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mN4EJX7HwAGbAKneVgWEwAAAABJRU5ErkJggg=='),
);
final _green = MemoryImage(
  base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mOw63P8DwAEKAINbsSykwAAAABJRU5ErkJggg=='),
);
final _blue = MemoryImage(
  base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mOwbvr2HwAFYgKzQLzFTwAAAABJRU5ErkJggg=='),
);

void main() {
  setUpAll(loadFonts);

  testWidgets('Given an undecodable image When the tile is built Then it shows the broken fallback', (tester) async {
    await pumpUi(
      tester,
      SizedBox(
        width: 200,
        child: AppGalleryTile(
          image: MemoryImage(Uint8List.fromList([0, 1, 2, 3])),
          height: 120,
          cacheWidth: 200,
          brokenLabel: 'Could not load',
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byIcon(AppIcons.brokenImage), findsOneWidget);
    expect(find.text('Could not load'), findsOneWidget);

    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a tappable tile When it is tapped Then it reports the press and exposes the action label', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;

    await pumpUi(
      tester,
      SizedBox(
        width: 200,
        child: AppGalleryTile(
          image: _red,
          height: 120,
          cacheWidth: 200,
          semanticLabel: 'Red image',
          actionSemanticLabel: 'Open photo',
          onTap: () => taps++,
        ),
      ),
    );

    expect(find.bySemanticsLabel('Open photo'), findsOneWidget);

    await tester.tap(find.byType(AppGalleryTile));
    await tester.pump();
    expect(taps, 1);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('Given a decorator When its child is tapped Then the tile still reports the press', (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;

    await pumpUi(
      tester,
      SizedBox(
        width: 200,
        child: AppGalleryTile(
          image: _red,
          height: 120,
          cacheWidth: 200,
          decorator: const Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: EdgeInsets.all(8),
              child: AppBadge(label: '3'),
            ),
          ),
          onTap: () => taps++,
        ),
      ),
    );

    await tester.tapAt(tester.getCenter(find.text('3')));
    await tester.pump();
    expect(taps, 1);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('Given a non-tappable tile When it is built Then it exposes only its image label', (tester) async {
    final semantics = tester.ensureSemantics();

    await pumpUi(
      tester,
      SizedBox(
        width: 200,
        child: AppGalleryTile(image: _red, height: 120, cacheWidth: 200, semanticLabel: 'Library photo'),
      ),
    );

    expect(find.bySemanticsLabel('Library photo'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('Given tiles under the dark theme When rendered Then the tone scene is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _toneScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_gallery_tile_tones_dark.png'));
  });

  testWidgets('Given tiles under the light theme When rendered Then the tone scene is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.light, child: _toneScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_gallery_tile_tones_light.png'));
  });

  testWidgets('Given a broken tile When rendered Then the fallback scene is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _brokenScene(), viewport: const Size(300, 180));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_gallery_tile_broken_dark.png'));
  });

  testWidgets('Given a hovered tile When rendered Then the hover scene is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _hoverScene());

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byKey(const ValueKey('gallery-hover'))));
    await tester.pumpAndSettle();

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_gallery_tile_hover_dark.png'));
  });
}

const _goldenKey = ValueKey('app-gallery-tile-golden');
const _goldenViewport = Size(560, 170);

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
      child: Material(
        type: MaterialType.transparency,
        child: Center(child: child),
      ),
    ),
  );
}

Widget _toneScene() {
  return Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      _tile(image: _red, tone: AppGalleryImageTone.neutral, badge: '12'),
      _tile(image: _green, tone: AppGalleryImageTone.muted, muted: true, badge: 'Muted'),
      _tile(image: _blue, tone: AppGalleryImageTone.danger, badge: 'Delete'),
    ],
  );
}

Widget _tile({
  required ImageProvider image,
  required AppGalleryImageTone tone,
  required String badge,
  bool muted = false,
}) {
  return SizedBox(
    width: 160,
    child: AppGalleryTile(
      image: image,
      height: 110,
      cacheWidth: 160,
      tone: tone,
      muted: muted,
      onTap: _noop,
      decorator: Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: AppBadge(label: badge),
        ),
      ),
    ),
  );
}

Widget _brokenScene() {
  return SizedBox(
    width: 200,
    child: AppGalleryTile(
      image: MemoryImage(Uint8List.fromList([0, 1, 2, 3])),
      height: 140,
      cacheWidth: 200,
      brokenLabel: 'Could not load',
    ),
  );
}

Widget _hoverScene() {
  return Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      SizedBox(
        width: 180,
        child: AppGalleryTile(
          key: const ValueKey('gallery-hover'),
          image: _red,
          height: 120,
          cacheWidth: 180,
          semanticLabel: 'Hover',
          onTap: _noop,
        ),
      ),
      SizedBox(
        width: 180,
        child: AppGalleryTile(image: _blue, height: 120, cacheWidth: 180, semanticLabel: 'Rest', onTap: _noop),
      ),
    ],
  );
}

void _noop() {}
