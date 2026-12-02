import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../helpers.dart';

void main() {
  testWidgets('Given the default mark When it is built Then it renders the themed SVG', (tester) async {
    await pumpUi(tester, const PhloretoMark());
    await tester.pumpAndSettle();

    expect(find.byType(SvgPicture), findsOneWidget);
  });

  testWidgets('Given dark, light and monotone marks When they are built Then each renders an SVG', (tester) async {
    for (final mark in const [PhloretoMark.dark(), PhloretoMark.light(), PhloretoMark.monotone()]) {
      await pumpUi(tester, mark);
      expect(find.byType(SvgPicture), findsOneWidget);
    }
  });

  testWidgets('Given the default mark under the dark theme When rendered Then the dark asset is captured', (
    tester,
  ) async {
    await _pumpMarkGolden(tester, const PhloretoMark(size: 96), theme: AppTheme.dark, viewport: Size(200, 200));

    await expectLater(
      find.byKey(const ValueKey('phloreto-mark-golden')),
      matchesGoldenFile('goldens/phloreto_mark_default_dark.png'),
    );
  });

  testWidgets('Given the default mark under the light theme When rendered Then the light asset is captured', (
    tester,
  ) async {
    await _pumpMarkGolden(tester, const PhloretoMark(size: 96), theme: AppTheme.light, viewport: Size(200, 200));

    await expectLater(
      find.byKey(const ValueKey('phloreto-mark-golden')),
      matchesGoldenFile('goldens/phloreto_mark_default_light.png'),
    );
  });

  testWidgets('Given the explicit mark constructors When rendered Then dark, light and monotone are captured', (
    tester,
  ) async {
    await _pumpMarkGolden(
      tester,
      const Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 24,
        children: [
          PhloretoMark.dark(size: 64),
          PhloretoMark.light(size: 64),
          PhloretoMark.monotone(size: 64, color: Colors.red),
        ],
      ),
      theme: AppTheme.dark,
      viewport: Size(420, 160),
    );

    await expectLater(
      find.byKey(const ValueKey('phloreto-mark-golden')),
      matchesGoldenFile('goldens/phloreto_mark_variants.png'),
    );
  });
}

Future<void> _pumpMarkGolden(
  WidgetTester tester,
  Widget mark, {
  required ThemeData theme,
  required Size viewport,
}) async {
  tester.view.physicalSize = viewport;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: RepaintBoundary(
        key: const ValueKey('phloreto-mark-golden'),
        child: ColoredBox(
          color: theme.extension<AppColors>()!.background,
          child: Center(child: mark),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
