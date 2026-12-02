import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('Given a panel When it is built Then it renders its child and settles', (tester) async {
    await pumpUi(tester, const AppPanel(child: Text('Library')));

    expect(find.text('Library'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a fixed width When the panel is built Then it measures that width', (tester) async {
    await pumpUi(tester, const AppPanel(width: 240, child: Text('Library')));

    expect(tester.getSize(find.byType(AppPanel)).width, 240);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given the default padding When the panel is built Then the child is inset equally on every edge', (
    tester,
  ) async {
    await pumpUi(tester, const AppPanel(child: Text('Library')));

    final insets = _insets(tester);

    expect(insets.left, greaterThan(0));
    expect(insets.left, closeTo(insets.right, 0.01));
    expect(insets.left, closeTo(insets.top, 0.01));
    expect(insets.left, closeTo(insets.bottom, 0.01));

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given custom padding When the panel is built Then the child is inset by the supplied values', (
    tester,
  ) async {
    await pumpUi(tester, const AppPanel(child: Text('Library')));
    final defaults = _insets(tester);

    await pumpUi(tester, const AppPanel(padding: EdgeInsets.fromLTRB(20, 4, 12, 8), child: Text('Library')));
    final custom = _insets(tester);

    expect(custom.left - defaults.left, 4);
    expect(custom.right - defaults.right, -4);
    expect(custom.top - defaults.top, -12);
    expect(custom.bottom - defaults.bottom, -8);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a panel under the dark theme When rendered Then the dark variants are captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _variantScene(AppTheme.dark));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_panel_variants_dark.png'));
  });

  testWidgets('Given a panel under the light theme When rendered Then the light variants are captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.light, child: _variantScene(AppTheme.light));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_panel_variants_light.png'));
  });

  testWidgets('Given narrow panels When rendered Then the stacked layout is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _narrowScene(AppTheme.dark), viewport: const Size(260, 260));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_panel_narrow_dark.png'));
  });
}

const _goldenKey = ValueKey('app-panel-golden');
const _goldenViewport = Size(560, 280);

EdgeInsets _insets(WidgetTester tester) {
  final panel = tester.getRect(find.byType(AppPanel));
  final child = tester.getRect(find.text('Library'));

  return EdgeInsets.fromLTRB(
    child.left - panel.left,
    child.top - panel.top,
    panel.right - child.right,
    panel.bottom - child.bottom,
  );
}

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
        child: Center(child: child),
      ),
    ),
  );
}

Widget _variantScene(ThemeData theme) {
  final colors = theme.extension<AppColors>()!;

  return SizedBox(
    width: 500,
    child: Wrap(
      spacing: 12,
      runSpacing: 12,
      alignment: WrapAlignment.center,
      children: [
        AppPanel(
          child: SizedBox(
            width: 180,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                Text('Default', style: theme.textTheme.titleSmall),
                Text('Surface with theme border.', style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ),
        AppPanel(
          color: colors.primaryWash,
          borderColor: colors.primaryBorder,
          radius: AppRadii.lg,
          child: SizedBox(
            width: 180,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                Text('Accented', style: theme.textTheme.titleSmall),
                Text('Custom color and radius.', style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ),
        AppPanel(
          width: 180,
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Text('Compact', style: theme.textTheme.titleSmall),
              Text('Fixed width and tight padding.', style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _narrowScene(ThemeData theme) {
  return SizedBox(
    width: 220,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        AppPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Text('Narrow panel', style: theme.textTheme.titleSmall),
              Text('Content wraps when the panel is constrained.', style: theme.textTheme.bodySmall),
            ],
          ),
        ),
        AppPanel(
          color: theme.extension<AppColors>()!.surfaceRaised,
          child: Text('Raised surface', style: theme.textTheme.bodyMedium),
        ),
      ],
    ),
  );
}
