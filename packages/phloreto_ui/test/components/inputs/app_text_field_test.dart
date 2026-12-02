import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('Given a label and hint When the field is built Then both texts render', (tester) async {
    await pumpUi(
      tester,
      const SizedBox(
        width: 360,
        child: AppTextField(labelText: 'Name', hintText: 'Unnamed'),
      ),
    );

    expect(find.text('Name'), findsOneWidget);
    expect(find.text('Unnamed'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given typed text When it changes and is submitted Then the callbacks receive it', (tester) async {
    final changes = <String>[];
    final submitted = <String>[];

    await pumpUi(
      tester,
      SizedBox(
        width: 360,
        child: AppTextField(
          labelText: 'Name',
          textInputAction: TextInputAction.done,
          onChanged: changes.add,
          onSubmitted: submitted.add,
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Alice');
    await tester.pump();
    expect(changes, ['Alice']);

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(submitted, ['Alice']);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given an autofocused field When it is built Then the supplied node owns focus', (tester) async {
    final focusNode = FocusNode(debugLabel: 'text-field-autofocus');
    addTearDown(focusNode.dispose);

    await pumpUi(
      tester,
      SizedBox(
        width: 360,
        child: AppTextField(labelText: 'Name', autofocus: true, focusNode: focusNode),
      ),
    );

    expect(focusNode.hasPrimaryFocus, isTrue);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a disabled field When it is tapped Then focus is not taken', (tester) async {
    final focusNode = FocusNode(debugLabel: 'text-field-disabled');
    addTearDown(focusNode.dispose);

    await pumpUi(
      tester,
      SizedBox(
        width: 360,
        child: AppTextField(labelText: 'Name', enabled: false, focusNode: focusNode),
      ),
    );

    await tester.tap(find.byType(AppTextField));
    await tester.pump();

    expect(focusNode.hasFocus, isFalse);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given character and custom widths When the field is built Then it sizes by them', (tester) async {
    Future<double> widthFor(AppTextFieldWidth width, {double? custom}) async {
      await pumpUi(tester, AppTextField(labelText: 'Name', width: width, customWidth: custom));
      await tester.pumpAndSettle();
      return tester.getSize(find.byType(AppTextField)).width;
    }

    final small = await widthFor(AppTextFieldWidth.small);
    final medium = await widthFor(AppTextFieldWidth.medium);
    final large = await widthFor(AppTextFieldWidth.large);

    expect(small, lessThan(medium));
    expect(medium, lessThan(large));
    expect(await widthFor(AppTextFieldWidth.custom, custom: 250), 250);
  });

  testWidgets('Given an expanded field When it is built Then it fills the available width', (tester) async {
    await pumpUi(
      tester,
      const SizedBox(
        width: 500,
        child: AppTextField(labelText: 'Name', width: AppTextFieldWidth.expanded),
      ),
    );

    expect(tester.getSize(find.byType(AppTextField)).width, 500);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a fixed width When the text scale changes Then the field grows', (tester) async {
    Future<double> widthAt(double scale) async {
      await pumpUi(
        tester,
        const AppTextField(labelText: 'Name', width: AppTextFieldWidth.medium),
        textScale: scale,
      );
      await tester.pumpAndSettle();
      return tester.getSize(find.byType(AppTextField)).width;
    }

    expect(await widthAt(2), greaterThan(await widthAt(1)));
  });

  testWidgets('Given text field sizes under the dark theme When rendered Then the size ladder is captured', (
    tester,
  ) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _sizeScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_text_field_sizes_dark.png'));
  });

  testWidgets('Given text field states under the dark theme When rendered Then the states are captured', (
    tester,
  ) async {
    final focusNode = FocusNode(debugLabel: 'golden-focus');
    addTearDown(focusNode.dispose);

    await _pumpGolden(tester, theme: AppTheme.dark, child: _stateScene(focusNode));

    focusNode.requestFocus();
    await tester.pumpAndSettle();

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_text_field_states_dark.png'));
  });

  testWidgets('Given text field states under the light theme When rendered Then the states are captured', (
    tester,
  ) async {
    await _pumpGolden(tester, theme: AppTheme.light, child: _stateScene(null));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_text_field_states_light.png'));
  });
}

const _goldenKey = ValueKey('app-text-field-golden');
const _goldenViewport = Size(560, 300);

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

Widget _sizeScene() {
  return const SizedBox(
    width: 480,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [
        AppTextField(labelText: 'Small', width: AppTextFieldWidth.small),
        AppTextField(labelText: 'Medium', width: AppTextFieldWidth.medium),
        AppTextField(labelText: 'Large', width: AppTextFieldWidth.large),
        AppTextField(labelText: 'Title', size: AppTextFieldSize.title, width: AppTextFieldWidth.medium),
      ],
    ),
  );
}

Widget _stateScene(FocusNode? focusNode) {
  return SizedBox(
    width: 420,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 14,
      children: [
        const AppTextField(labelText: 'Default', hintText: 'Unnamed'),
        AppTextField(labelText: 'Focused', hintText: 'Alice', focusNode: focusNode),
        const AppTextField(labelText: 'Disabled', hintText: 'Unavailable', enabled: false),
        const AppTextField(labelText: 'Muted', hintText: 'Secondary', muted: true),
      ],
    ),
  );
}
