import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('Given a selected row When it is built Then it renders the selected glyph', (tester) async {
    await pumpUi(
      tester,
      const SizedBox(width: 420, child: AppPersonPickerRow(name: 'Alice', selected: true, showSelection: true)),
    );

    expect(find.text('Alice'), findsOneWidget);
    expect(find.byIcon(Symbols.check_circle_rounded), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given an unselected row When it is built Then it renders the unselected glyph', (tester) async {
    await pumpUi(tester, const SizedBox(width: 420, child: AppPersonPickerRow(name: 'Alice', showSelection: true)));

    expect(find.byIcon(Symbols.radio_button_unchecked_rounded), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given showSelection is false When the row is built Then the selection glyph is hidden', (tester) async {
    await pumpUi(tester, const SizedBox(width: 420, child: AppPersonPickerRow(name: 'Alice')));

    expect(find.byType(Icon), findsNothing);
    expect(find.text('Alice'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given an enabled row When it is tapped Then it calls onTap', (tester) async {
    var taps = 0;
    await pumpUi(
      tester,
      SizedBox(
        width: 420,
        child: AppPersonPickerRow(name: 'Alice', onTap: () => taps++),
      ),
    );

    await tester.tap(find.text('Alice'));
    await tester.pump();
    expect(taps, 1);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a disabled row When it is tapped Then it does not call onTap', (tester) async {
    var taps = 0;
    await pumpUi(
      tester,
      SizedBox(
        width: 420,
        child: AppPersonPickerRow(name: 'Alice', enabled: false, onTap: () => taps++),
      ),
    );

    await tester.tap(find.text('Alice'));
    await tester.pump();
    expect(taps, 0);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a placeholder override When the row is built Then it uses that placeholder', (tester) async {
    await pumpUi(
      tester,
      const SizedBox(
        width: 420,
        child: AppPersonPickerRow(name: 'Create a new person…', avatarPlaceholder: '+'),
      ),
    );

    expect(find.text('+'), findsOneWidget);
    expect(find.text('Create a new person…'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a trailing slot When the row is built Then it renders it', (tester) async {
    await pumpUi(
      tester,
      const SizedBox(
        width: 420,
        child: AppPersonPickerRow(name: 'Alice', trailing: Text('12 images')),
      ),
    );

    expect(find.text('12 images'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a long name in a narrow row When it is built Then it ellipsizes without overflowing', (
    tester,
  ) async {
    const name = 'Alexandria Montgomery Fitzwilliam';

    await pumpUi(tester, const SizedBox(width: 220, child: AppPersonPickerRow(name: name)));

    expect(find.text(name), findsOneWidget);
    expect(tester.getSize(find.byType(AppPersonPickerRow)).width, 220);
    expect(tester.takeException(), isNull);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('Given picker rows under the dark theme When rendered Then the dark variants are captured', (
    tester,
  ) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _variantScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_person_picker_row_variants_dark.png'));
  });

  testWidgets('Given picker rows under the light theme When rendered Then the light variants are captured', (
    tester,
  ) async {
    await _pumpGolden(tester, theme: AppTheme.light, child: _variantScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_person_picker_row_variants_light.png'));
  });

  testWidgets('Given a narrow picker row When rendered Then the ellipsis scene is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _narrowScene(), viewport: const Size(320, 140));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_person_picker_row_narrow_dark.png'));
  });
}

const _goldenKey = ValueKey('app-person-picker-row-golden');
const _goldenViewport = Size(520, 360);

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

Widget _variantScene() {
  return const SizedBox(
    width: 420,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        AppPersonPickerRow(name: 'Alice', selected: true, showSelection: true),
        AppPersonPickerRow(name: 'Bob', showSelection: true),
        AppPersonPickerRow(name: 'Carol', showSelection: true, enabled: false),
        AppPersonPickerRow(name: 'Create a new person…', avatarPlaceholder: '+'),
        AppPersonPickerRow(
          name: 'Dave',
          trailing: AppBadge(label: '12'),
        ),
        AppPersonPickerRow(
          name: 'Alexandria Montgomery',
          trailing: AppBadge(label: '3'),
        ),
      ],
    ),
  );
}

Widget _narrowScene() {
  return const SizedBox(
    width: 220,
    child: AppPersonPickerRow(
      name: 'Alexandria Montgomery Fitzwilliam',
      showSelection: true,
      trailing: AppBadge(label: '12'),
    ),
  );
}
