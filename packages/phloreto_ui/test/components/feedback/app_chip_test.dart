import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('Given a chip with an icon When it is built Then it renders the label and icon', (tester) async {
    await pumpUi(tester, const AppChip(label: 'People', icon: Symbols.group_rounded));

    expect(find.text('People'), findsOneWidget);
    expect(find.byIcon(Symbols.group_rounded), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a chip without an icon When it is built Then it renders only the label', (tester) async {
    await pumpUi(tester, const AppChip(label: 'All'));

    expect(find.text('All'), findsOneWidget);
    expect(find.byType(Icon), findsNothing);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given every tone When the chips are built Then each label renders', (tester) async {
    await pumpUi(
      tester,
      const Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          AppChip(label: 'Neutral'),
          AppChip(label: 'Primary', tone: AppChipTone.primary),
          AppChip(label: 'Success', tone: AppChipTone.success),
          AppChip(label: 'Danger', tone: AppChipTone.danger),
        ],
      ),
    );

    expect(find.text('Neutral'), findsOneWidget);
    expect(find.text('Primary'), findsOneWidget);
    expect(find.text('Success'), findsOneWidget);
    expect(find.text('Danger'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given chips under the dark theme When rendered Then the dark tones are captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _toneScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_chip_tones_dark.png'));
  });

  testWidgets('Given chips under the light theme When rendered Then the light tones are captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.light, child: _toneScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_chip_tones_light.png'));
  });

  testWidgets('Given chips with icons When rendered Then the icon scene is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _iconScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_chip_icons_dark.png'));
  });
}

const _goldenKey = ValueKey('app-chip-golden');
const _goldenViewport = Size(520, 150);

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
      AppChip(label: 'Neutral'),
      AppChip(label: 'Primary', tone: AppChipTone.primary),
      AppChip(label: 'Success', tone: AppChipTone.success),
      AppChip(label: 'Danger', tone: AppChipTone.danger),
    ],
  );
}

Widget _iconScene() {
  return const Wrap(
    spacing: 10,
    runSpacing: 10,
    alignment: WrapAlignment.center,
    children: [
      AppChip(label: 'Photos', icon: Symbols.photo_library_rounded),
      AppChip(label: 'People', icon: Symbols.group_rounded, tone: AppChipTone.primary),
      AppChip(label: 'Synced', icon: Symbols.check_circle_rounded, tone: AppChipTone.success),
      AppChip(label: 'Needs review', icon: Symbols.warning_rounded, tone: AppChipTone.danger),
    ],
  );
}
