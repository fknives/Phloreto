import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../helpers.dart';

const _longMessage =
    'Merge keeps the target name and photo. The other people are removed from the library after confirming.';

void main() {
  setUpAll(loadFonts);

  testWidgets('Given a tooltip When it is built Then the message is available and the child renders', (tester) async {
    await pumpUi(
      tester,
      const AppTooltip(
        message: 'Pick a folder',
        child: AppButton(label: 'Browse', onPressed: _noop),
      ),
    );

    expect(find.byTooltip('Pick a folder'), findsOneWidget);
    expect(find.text('Browse'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a hovered target When the pointer rests Then the tooltip message is shown', (tester) async {
    await pumpUi(
      tester,
      const AppTooltip(
        message: 'Pick a folder',
        child: AppButton(label: 'Browse', onPressed: _noop),
      ),
    );

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.text('Browse')));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Pick a folder'), findsOneWidget);

    await mouse.moveTo(const Offset(2, 2));
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a text scale When the tooltip is shown Then its text width grows', (tester) async {
    Future<double> shownWidth({required double textScale}) async {
      await pumpUi(
        tester,
        const AppTooltip(
          message: _longMessage,
          child: AppButton(label: 'Browse', onPressed: _noop),
        ),
        textScale: textScale,
      );

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(find.text('Browse')));
      await tester.pump(const Duration(milliseconds: 600));

      final width = tester.getSize(find.text(_longMessage)).width;
      await mouse.removePointer();
      await tester.pump();
      return width;
    }

    final base = await shownWidth(textScale: 1);
    final scaled = await shownWidth(textScale: 2);

    expect(scaled, greaterThan(base));

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a tooltip under the dark theme When rendered Then the dark scene is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _tooltipScene('Pick a folder'));
    await _hover(tester, 'Pick a folder');

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_tooltip_dark.png'));
  });

  testWidgets('Given a tooltip under the light theme When rendered Then the light scene is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.light, child: _tooltipScene('Pick a folder'));
    await _hover(tester, 'Pick a folder');

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_tooltip_light.png'));
  });

  testWidgets('Given a long tooltip When rendered Then the wrapped scene is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _tooltipScene(_longMessage), viewport: const Size(640, 240));
    await _hover(tester, _longMessage);

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_tooltip_wrapped_dark.png'));
  });
}

void _noop() {}

const _goldenKey = ValueKey('app-tooltip-golden');
const _goldenViewport = Size(560, 240);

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
      builder: (context, app) => RepaintBoundary(
        key: _goldenKey,
        child: ColoredBox(color: theme.extension<AppColors>()!.background, child: app!),
      ),
      home: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(child: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _hover(WidgetTester tester, String message) async {
  final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
  addTearDown(mouse.removePointer);
  await mouse.addPointer(location: Offset.zero);
  await mouse.moveTo(tester.getCenter(find.text('Browse')));
  await tester.pump(const Duration(milliseconds: 600));
  expect(find.text(message), findsOneWidget);
  await tester.pumpAndSettle();
}

Widget _tooltipScene(String message) {
  return AppTooltip(
    message: message,
    child: AppButton(label: 'Browse', onPressed: _noop),
  );
}
