import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('Given a primary face box When it is built Then it shows the label and settles', (tester) async {
    await pumpUi(
      tester,
      const SizedBox(
        width: 160,
        height: 100,
        child: AppFaceBox(label: 'Alice', tone: AppFaceBoxTone.primary),
      ),
    );

    expect(find.text('Alice'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a highlighted neutral face box When it is built Then it shows the label and settles', (
    tester,
  ) async {
    await pumpUi(
      tester,
      const SizedBox(
        width: 160,
        height: 100,
        child: AppFaceBox(label: 'Unassigned', tone: AppFaceBoxTone.neutral, highlighted: true),
      ),
    );

    expect(find.text('Unassigned'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a narrow face box and a long label When it is built Then the label fits without overflowing', (
    tester,
  ) async {
    await pumpUi(
      tester,
      const SizedBox(
        width: 70,
        height: 80,
        child: AppFaceBox(label: 'A very long face label', tone: AppFaceBoxTone.neutral),
      ),
    );

    expect(find.text('A very long face label'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a face box When it is built Then semantics exposes its label', (tester) async {
    final semantics = tester.ensureSemantics();

    await pumpUi(
      tester,
      const SizedBox(
        width: 160,
        height: 100,
        child: AppFaceBox(label: 'Alice', tone: AppFaceBoxTone.primary),
      ),
    );

    expect(tester.getSemantics(find.byType(AppFaceBox)).label, contains('Alice'));

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('Given face boxes under the dark theme When rendered Then the tone scene is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _toneScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_face_box_tones_dark.png'));
  });

  testWidgets('Given face boxes under the light theme When rendered Then the tone scene is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.light, child: _toneScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_face_box_tones_light.png'));
  });

  testWidgets('Given highlighted face boxes When rendered Then the highlight scene is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _highlightScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_face_box_highlight_dark.png'));
  });
}

const _goldenKey = ValueKey('app-face-box-golden');
const _goldenViewport = Size(380, 240);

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
  return _stage(
    primary: const AppFaceBox(label: 'Alice', tone: AppFaceBoxTone.primary),
    neutral: const AppFaceBox(label: 'Unassigned', tone: AppFaceBoxTone.neutral),
  );
}

Widget _highlightScene() {
  return _stage(
    primary: const AppFaceBox(label: 'Alice', tone: AppFaceBoxTone.primary, highlighted: true),
    neutral: const AppFaceBox(label: 'Unassigned', tone: AppFaceBoxTone.neutral, highlighted: true),
  );
}

Widget _stage({required Widget primary, required Widget neutral}) {
  return Builder(
    builder: (context) {
      final colors = Theme.of(context).extension<AppColors>()!;
      return SizedBox(
        width: 340,
        height: 190,
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(color: colors.surfaceRaised, borderRadius: AppRadii.mdAll),
              ),
            ),
            Positioned(left: 36, top: 56, width: 110, height: 104, child: primary),
            Positioned(left: 190, top: 34, width: 118, height: 134, child: neutral),
          ],
        ),
      );
    },
  );
}
