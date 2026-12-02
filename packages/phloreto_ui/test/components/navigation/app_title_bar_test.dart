import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('Given a title When the bar is built Then the title is rendered and the bar settles', (tester) async {
    await pumpUi(tester, const SizedBox(width: 640, child: AppTitleBar(title: 'Library')));

    expect(find.text('Library'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given custom chrome When the bar is built Then title widget, leading, actions and back are used', (
    tester,
  ) async {
    var backCalls = 0;

    await pumpUi(
      tester,
      SizedBox(
        width: 640,
        child: AppTitleBar(
          title: 'Fallback',
          titleWidget: const Text('Custom title'),
          onBack: () => backCalls++,
          backTooltip: 'Back',
          leading: const Icon(AppIcons.pushPin),
          actions: [AppButton(label: 'Merge…', onPressed: _noop)],
        ),
      ),
    );

    expect(find.text('Custom title'), findsOneWidget);
    expect(find.text('Fallback'), findsNothing);
    expect(find.byIcon(AppIcons.pushPin), findsOneWidget);
    expect(find.text('Merge…'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    expect(backCalls, 1);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a narrow bar and a long title When it is built Then the title fits without overflowing', (
    tester,
  ) async {
    const title = 'A very long library title that cannot fit on one narrow line';

    await pumpUi(tester, const SizedBox(width: 200, child: AppTitleBar(title: title)));

    expect(find.text(title), findsOneWidget);
    expect(tester.getSize(find.byType(AppTitleBar)).width, 200);
    expect(tester.getSize(find.byType(AppTitleBar)).height, lessThan(AppSizes.titleBarHeight + 2));

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given tall chrome When the bar is built Then back and actions share the top inset', (tester) async {
    await pumpUi(
      tester,
      SizedBox(
        width: 640,
        child: AppTitleBar(
          title: 'Person',
          centerContent: false,
          onBack: _noop,
          backTooltip: 'Back',
          leading: const AppAvatar(placeholder: 'M', size: 88),
          actions: [AppButton(label: 'Merge…', size: AppButtonSize.titleBar, onPressed: _noop)],
        ),
      ),
    );

    expect(tester.getTopLeft(find.byTooltip('Back')).dy, tester.getTopLeft(find.byType(AppButton)).dy);
    expect(tester.getSize(find.byType(AppTitleBar)).height, greaterThan(AppSizes.titleBarHeight));

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given large text When the bar is built Then text actions grow instead of clipping', (tester) async {
    await pumpUi(
      tester,
      SizedBox(
        width: 640,
        child: AppTitleBar(
          title: 'Person',
          centerContent: false,
          onBack: _noop,
          backTooltip: 'Back',
          actions: [AppButton(label: 'Merge…', size: AppButtonSize.titleBar, onPressed: _noop)],
        ),
      ),
      textScale: 4,
    );

    final actionHeight = tester.getSize(find.byType(AppButton)).height;
    expect(actionHeight, greaterThan(AppSizes.controlTitleBar));
    expect(tester.getSize(find.byType(AppTitleBar)).height, greaterThan(actionHeight));

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a text scale When the bar is built Then the title grows instead of clipping', (tester) async {
    const textScale = 3.0;

    await pumpUi(
      tester,
      const SizedBox(width: 640, child: AppTitleBar(title: 'A long title')),
      textScale: textScale,
    );

    final title = tester.widget<Text>(find.text('A long title'));
    final titleHeight = title.style!.fontSize! * title.style!.height! * textScale;
    expect(tester.getSize(find.byType(AppTitleBar)).height, greaterThanOrEqualTo(titleHeight));

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  test('Given a back action without a tooltip When the bar is constructed Then it is rejected', () {
    expect(() => AppTitleBar(title: 'Library', onBack: _noop), throwsAssertionError);
  });

  testWidgets('Given a title bar under the dark theme When rendered Then the dark scene is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _defaultScene('People'));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_title_bar_dark.png'));
  });

  testWidgets('Given a title bar under the light theme When rendered Then the light scene is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.light, child: _defaultScene('People'));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_title_bar_light.png'));
  });

  testWidgets('Given tall chrome When rendered Then the top-aligned scene is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _tallScene(), viewport: const Size(640, 140));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_title_bar_tall_dark.png'));
  });
}

void _noop() {}

const _goldenKey = ValueKey('app-title-bar-golden');
const _goldenViewport = Size(640, 64);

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
}

Widget _goldenScene({required ThemeData theme, required Widget child}) {
  return RepaintBoundary(
    key: _goldenKey,
    child: ColoredBox(
      color: theme.extension<AppColors>()!.background,
      child: Material(
        type: MaterialType.transparency,
        child: Align(alignment: Alignment.topCenter, child: child),
      ),
    ),
  );
}

Widget _defaultScene(String title) {
  return SizedBox(
    width: 640,
    child: AppTitleBar(
      title: title,
      onBack: _noop,
      backTooltip: 'Back',
      leading: const AppAvatar(placeholder: 'M', size: 32),
      actions: [
        AppIconButton(icon: AppIcons.search, tooltip: 'Search', variant: AppButtonVariant.ghost, onPressed: _noop),
        AppButton(label: 'Merge…', size: AppButtonSize.titleBar, onPressed: _noop),
      ],
    ),
  );
}

Widget _tallScene() {
  return SizedBox(
    width: 640,
    child: AppTitleBar(
      title: 'Person',
      centerContent: true,
      onBack: _noop,
      backTooltip: 'Back',
      leading: Padding(
        padding: EdgeInsetsGeometry.symmetric(vertical: 12),
        child: AppAvatar(placeholder: 'M', size: 88),
      ),
      actions: [AppButton(label: 'Merge…', size: AppButtonSize.titleBar, onPressed: _noop)],
    ),
  );
}
