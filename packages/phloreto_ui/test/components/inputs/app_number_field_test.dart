import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('Given textMax is omitted When a typed value exceeds max Then max is reported', (tester) async {
    final changes = <double>[];
    await pumpUi(
      tester,
      AppNumberField(label: 'Min score', value: 0.5, min: 0, max: 1, decimals: 2, onChanged: changes.add),
    );

    await tester.enterText(find.byType(TextField), '2');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(changes.first, 1);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given textMax above max When a typed value exceeds it Then textMax is reported', (tester) async {
    final changes = <double>[];
    await pumpUi(
      tester,
      AppNumberField(label: 'Min score', value: 0.5, min: 0, max: 1, decimals: 2, textMax: 1.5, onChanged: changes.add),
    );

    await tester.enterText(find.byType(TextField), '2');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(changes.first, 1.5);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given unlimited textMax When a typed value exceeds max Then the typed value is reported', (
    tester,
  ) async {
    final changes = <double>[];
    await pumpUi(
      tester,
      AppNumberField(
        label: 'Min score',
        value: 0.5,
        min: 0,
        max: 1,
        decimals: 2,
        textMax: double.infinity,
        onChanged: changes.add,
      ),
    );

    await tester.enterText(find.byType(TextField), '2');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(changes.first, 2);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  test('Given textMax below max When the field is constructed Then it is rejected', () {
    expect(
      () => AppNumberField(
        label: 'Min score',
        value: 0.5,
        min: 0,
        max: 1,
        decimals: 2,
        textMax: 0.9,
        onChanged: _noopValue,
      ),
      throwsAssertionError,
    );
  });

  testWidgets('Given a typed value below min When it is submitted Then the minimum is reported', (tester) async {
    final changes = <double>[];
    await pumpUi(
      tester,
      AppNumberField(label: 'Min score', value: 0.5, min: 0.2, max: 1, decimals: 2, onChanged: changes.add),
    );

    await tester.enterText(find.byType(TextField), '0,1');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(changes.first, 0.2);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a focused field When focus is lost Then the typed value is committed', (tester) async {
    final changes = <double>[];
    await pumpUi(
      tester,
      AppNumberField(label: 'Min score', value: 0.5, min: 0, max: 1, decimals: 2, onChanged: changes.add),
    );

    await tester.enterText(find.byType(TextField), '0,25');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();

    expect(changes, [0.25]);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a description and tooltip When the field is built Then both are available', (tester) async {
    await pumpUi(
      tester,
      AppNumberField(
        label: 'Min score',
        value: 0.5,
        min: 0,
        max: 1,
        decimals: 2,
        description: 'Faces below this score are ignored.',
        tooltip: 'Higher values keep fewer faces.',
        onChanged: _noopValue,
      ),
    );

    expect(find.text('Faces below this score are ignored.'), findsOneWidget);
    expect(find.byTooltip('Higher values keep fewer faces.'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a narrow width When the field is built Then the slider stacks below the label', (tester) async {
    Future<bool> sliderBelowLabel(double width) async {
      await pumpUi(
        tester,
        SizedBox(
          width: width,
          child: AppNumberField(label: 'Min score', value: 0.5, min: 0, max: 1, decimals: 2, onChanged: _noopValue),
        ),
      );
      await tester.pumpAndSettle();

      final labelBottom = tester.getBottomLeft(find.text('Min score')).dy;
      final sliderTop = tester.getTopLeft(find.byType(Slider)).dy;
      return sliderTop > labelBottom;
    }

    expect(await sliderBelowLabel(300), isTrue);
    expect(await sliderBelowLabel(600), isFalse);
  });

  testWidgets('Given a number field under the dark theme When rendered Then the inline scene is captured', (
    tester,
  ) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _inlineScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_number_field_inline_dark.png'));
  });

  testWidgets('Given a number field under the light theme When rendered Then the inline scene is captured', (
    tester,
  ) async {
    await _pumpGolden(tester, theme: AppTheme.light, child: _inlineScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_number_field_inline_light.png'));
  });

  testWidgets('Given a compact number field When rendered Then the stacked scene is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _compactScene(), viewport: const Size(420, 220));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_number_field_compact_dark.png'));
  });

  testWidgets('Given a disabled number field When rendered Then the disabled scene is captured', (tester) async {
    await _pumpGolden(
      tester,
      theme: AppTheme.dark,
      child: _inlineScene(enabled: false),
      viewport: const Size(640, 120),
    );

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_number_field_disabled_dark.png'));
  });
}

void _noopValue(double _) {}

const _goldenKey = ValueKey('app-number-field-golden');
const _goldenViewport = Size(680, 120);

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

Widget _inlineScene({bool enabled = true}) {
  return SizedBox(
    width: 580,
    child: AppNumberField(
      label: 'Min match score',
      value: 0.65,
      min: 0,
      max: 1,
      decimals: 2,
      enabled: enabled,
      description: 'Faces below this score are ignored.',
      tooltip: 'Higher values keep fewer faces.',
      onChanged: _noopValue,
    ),
  );
}

Widget _compactScene() {
  return SizedBox(
    width: 340,
    child: AppNumberField(
      label: 'Min match score',
      value: 0.65,
      min: 0,
      max: 1,
      decimals: 2,
      description: 'Faces below this score are ignored.',
      tooltip: 'Higher values keep fewer faces.',
      onChanged: _noopValue,
    ),
  );
}
