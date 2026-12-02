import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../helpers.dart';

final _face1 = MemoryImage(File('catalog/assets/mock/Fatal_Error_2020.face1.jpg').readAsBytesSync());

void main() {
  setUpAll(loadFonts);

  testWidgets('Given a placeholder name When the avatar is built Then it shows the uppercase initial', (tester) async {
    await pumpUi(tester, const AppAvatar(placeholder: 'alice'));

    expect(find.text('A'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given no placeholder When the avatar is built Then it shows a question mark', (tester) async {
    await pumpUi(tester, const AppAvatar());

    expect(find.text('?'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a blank placeholder When the avatar is built Then it shows a question mark', (tester) async {
    await pumpUi(tester, const AppAvatar(placeholder: '   '));

    expect(find.text('?'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given the face1 image When the avatar is built Then it renders at the requested size and settles', (
    tester,
  ) async {
    await pumpUi(
      tester,
      AppAvatar(
        image: _face1,
        crop: const Rect.fromLTWH(85, 75, 235, 235),
        imageSize: const Size(366, 366),
        size: 64,
        semanticLabel: 'Face 1',
      ),
    );

    expect(tester.getSize(find.byType(AppAvatar)).width, 64);
    expect(tester.takeException(), isNull);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('Given a source narrower than the cap When built Then it decodes the source width', (tester) async {
    await pumpUi(
      tester,
      AppAvatar(
        image: _face1,
        crop: const Rect.fromLTWH(100, 100, 80, 80),
        imageSize: const Size(366, 366),
        size: 56,
        semanticLabel: 'Face 1',
      ),
    );

    final image = tester.widget<Image>(find.descendant(of: find.byType(AppAvatar), matching: find.byType(Image)));
    final provider = image.image;

    expect(provider, isA<ResizeImage>());
    expect((provider as ResizeImage).width, 366);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a source wider than the cap When built Then it decodes at most 1080', (tester) async {
    await pumpUi(
      tester,
      AppAvatar(
        image: _face1,
        crop: const Rect.fromLTWH(100, 100, 100, 100),
        imageSize: const Size(4000, 3000),
        size: 56,
        semanticLabel: 'Face 1',
      ),
    );

    final image = tester.widget<Image>(find.descendant(of: find.byType(AppAvatar), matching: find.byType(Image)));
    final provider = image.image;

    expect(provider, isA<ResizeImage>());
    expect((provider as ResizeImage).width, AppAvatarMetrics.maxCacheWidth);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given an empty avatar When it is built Then it renders only the chrome', (tester) async {
    await pumpUi(tester, const AppAvatar(empty: true));

    expect(find.text('?'), findsNothing);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a semantic label When the avatar is built Then semantics exposes it', (tester) async {
    final semantics = tester.ensureSemantics();

    await pumpUi(tester, const AppAvatar(placeholder: 'Alice', semanticLabel: 'Alice'));

    final node = tester.getSemantics(
      find.descendant(of: find.byType(AppAvatar), matching: find.byType(Semantics)).first,
    );
    expect(node.label, contains('Alice'));

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('Given avatars under the dark theme When rendered Then the dark ladder is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _avatarScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_avatar_ladder_dark.png'));
  });

  testWidgets('Given avatars under the light theme When rendered Then the light ladder is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.light, child: _avatarScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_avatar_ladder_light.png'));
  });

  testWidgets('Given image avatars When rendered Then the image scene is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _imageScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_avatar_images_dark.png'));
  });
}

const _goldenKey = ValueKey('app-avatar-golden');
const _goldenViewport = Size(420, 140);

Future<void> _pumpGolden(WidgetTester tester, {required ThemeData theme, required Widget child}) async {
  tester.view.physicalSize = _goldenViewport;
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

Widget _avatarScene() {
  return const Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.end,
    spacing: 16,
    children: [
      AppAvatar(placeholder: 'a', size: 24),
      AppAvatar(placeholder: 'alice', size: 40),
      AppAvatar(placeholder: 'bob', size: 56),
      AppAvatar(empty: true, size: 56),
      AppAvatar(size: 56),
    ],
  );
}

Widget _imageScene() {
  return Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 20,
    children: [
      AppAvatar(image: _face1, size: 56, semanticLabel: 'Face 1'),
      AppAvatar(
        image: _face1,
        crop: const Rect.fromLTWH(85, 75, 235, 235),
        imageSize: const Size(366, 366),
        size: 56,
        semanticLabel: 'Face 1 crop',
      ),
    ],
  );
}
