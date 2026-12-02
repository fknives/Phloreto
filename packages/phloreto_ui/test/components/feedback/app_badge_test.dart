import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('Given a label When the badge is built Then it renders the label and settles', (tester) async {
    await pumpUi(tester, const AppBadge(label: '12'));

    expect(find.text('12'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given text labels When the badge is built Then it renders every tone', (tester) async {
    await pumpUi(
      tester,
      const Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          AppBadge(label: 'New'),
          AppBadge(label: 'Pro', tone: AppChipTone.success),
          AppBadge(label: 'Delete', tone: AppChipTone.danger),
          AppBadge(label: 'Draft', tone: AppChipTone.neutral),
        ],
      ),
    );

    expect(find.text('New'), findsOneWidget);
    expect(find.text('Pro'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    expect(find.text('Draft'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given badges under the dark theme When rendered Then the dark tones are captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _toneScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_badge_tones_dark.png'));
  });

  testWidgets('Given badges under the light theme When rendered Then the light tones are captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.light, child: _toneScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_badge_tones_light.png'));
  });
}

const _goldenKey = ValueKey('app-badge-golden');
const _goldenViewport = Size(420, 100);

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
  return const Wrap(
    spacing: 10,
    runSpacing: 10,
    alignment: WrapAlignment.center,
    children: [
      AppBadge(label: '3'),
      AppBadge(label: 'New'),
      AppBadge(label: 'Pro', tone: AppChipTone.success),
      AppBadge(label: 'Delete', tone: AppChipTone.danger),
      AppBadge(label: 'Draft', tone: AppChipTone.neutral),
    ],
  );
}
