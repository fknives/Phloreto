import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('Given a value above one When the meter is built Then it reports a full bar', (tester) async {
    final semantics = tester.ensureSemantics();

    await pumpUi(tester, const AppMeter(value: 1.5));

    expect(_semanticsValue(tester), '100');

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('Given a negative value When the meter is built Then it reports an empty bar', (tester) async {
    final semantics = tester.ensureSemantics();

    await pumpUi(tester, const AppMeter(value: -0.2));

    expect(_semanticsValue(tester), '0');

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('Given a fractional value When the meter is built Then it reports the rounded percentage', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    await pumpUi(tester, const SizedBox(width: 240, child: AppMeter(value: 0.456)));

    expect(_semanticsValue(tester), '46');

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('Given a custom height When the meter is built Then it fills that height', (tester) async {
    await pumpUi(tester, const SizedBox(width: 240, child: AppMeter(value: 0.4, height: 10)));

    expect(tester.getSize(find.byType(AppMeter)).height, 10);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a bounded width When the meter is built Then it fills the available width', (tester) async {
    await pumpUi(tester, const SizedBox(width: 240, child: AppMeter(value: 0.4)));

    expect(tester.getSize(find.byType(AppMeter)).width, 240);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a meter under the dark theme When rendered Then the value ladder is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _ladderScene(AppTheme.dark));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_meter_ladder_dark.png'));
  });

  testWidgets('Given a meter under the light theme When rendered Then the value ladder is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.light, child: _ladderScene(AppTheme.light));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_meter_ladder_light.png'));
  });

  testWidgets('Given custom colors and heights When rendered Then the custom scene is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _customScene(AppTheme.dark));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_meter_custom_dark.png'));
  });
}

const _goldenKey = ValueKey('app-meter-golden');
const _goldenViewport = Size(480, 320);

/// The progress semantics node exposes the clamped value as a whole percentage.
String _semanticsValue(WidgetTester tester) {
  final semantics = find.descendant(of: find.byType(AppMeter), matching: find.byType(Semantics)).first;
  return tester.getSemantics(semantics).value;
}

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

Widget _ladderScene(ThemeData theme) {
  const steps = [0.0, 0.25, 0.5, 0.75, 1.0];

  return SizedBox(
    width: 360,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        for (final value in steps) ...[
          Text('${(value * 100).round()}%', style: theme.textTheme.bodySmall),
          AppMeter(value: value),
        ],
      ],
    ),
  );
}

Widget _customScene(ThemeData theme) {
  final colors = theme.extension<AppColors>()!;

  return SizedBox(
    width: 360,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        AppMeter(value: 0.65, height: 12, color: colors.success, trackColor: colors.successWash),
        AppMeter(value: 0.35, height: 10, color: colors.warning, trackColor: colors.warningContainer),
        AppMeter(value: 0.2, height: 4, color: colors.danger),
      ],
    ),
  );
}
