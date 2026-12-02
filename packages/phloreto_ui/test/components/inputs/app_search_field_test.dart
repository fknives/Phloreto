import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('Given an empty query When the field is built Then it shows the glyph and hint without a clear action', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await _pump(tester, controller);

    expect(find.text('Search people'), findsOneWidget);
    expect(find.byIcon(Symbols.search_rounded), findsOneWidget);
    expect(find.byTooltip('Clear search'), findsNothing);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given typed text When it changes Then the field forwards it and shows the clear action', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final changes = <String>[];

    await _pump(tester, controller, onChanged: changes.add);
    await tester.enterText(find.byType(TextField), 'Alice');
    await tester.pump();

    expect(changes, ['Alice']);
    expect(controller.text, 'Alice');
    expect(find.byTooltip('Clear search'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a query When it is cleared Then the field empties and reports an empty query', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final changes = <String>[];

    await _pump(tester, controller, onChanged: changes.add);
    await tester.enterText(find.byType(TextField), 'Bob');
    await tester.pump();
    await tester.tap(find.byIcon(Symbols.close_rounded));
    await tester.pump();

    expect(controller.text, isEmpty);
    expect(changes.last, isEmpty);
    expect(find.byTooltip('Clear search'), findsNothing);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given text set on the controller When it changes Then the clear action appears', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await _pump(tester, controller);
    expect(find.byTooltip('Clear search'), findsNothing);

    controller.text = 'Carol';
    await tester.pump();
    expect(find.byTooltip('Clear search'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a disabled field with text When clear is tapped Then the query is kept', (tester) async {
    final controller = TextEditingController(text: 'Alice');
    addTearDown(controller.dispose);
    final changes = <String>[];

    await _pump(tester, controller, onChanged: changes.add, enabled: false);

    await tester.tapAt(tester.getCenter(find.byIcon(Symbols.close_rounded)));
    await tester.pump();

    expect(controller.text, 'Alice');
    expect(changes, isEmpty);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given an empty search field under the dark theme When rendered Then the empty scene is captured', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await _pumpGolden(tester, theme: AppTheme.dark, child: _searchScene(controller));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_search_field_empty_dark.png'));
  });

  testWidgets('Given a filled search field under the dark theme When rendered Then the filled scene is captured', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'Alice');
    addTearDown(controller.dispose);

    await _pumpGolden(tester, theme: AppTheme.dark, child: _searchScene(controller));
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_search_field_filled_dark.png'));
  });

  testWidgets('Given a filled search field under the light theme When rendered Then the filled scene is captured', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'Alice');
    addTearDown(controller.dispose);

    await _pumpGolden(tester, theme: AppTheme.light, child: _searchScene(controller));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_search_field_filled_light.png'));
  });

  testWidgets('Given a disabled search field When rendered Then the disabled scene is captured', (tester) async {
    final controller = TextEditingController(text: 'Alice');
    addTearDown(controller.dispose);

    await _pumpGolden(tester, theme: AppTheme.dark, child: _searchScene(controller, enabled: false));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_search_field_disabled_dark.png'));
  });
}

Future<void> _pump(
  WidgetTester tester,
  TextEditingController controller, {
  ValueChanged<String>? onChanged,
  bool enabled = true,
}) {
  return pumpUi(
    tester,
    SizedBox(
      width: 480,
      child: AppSearchField(
        controller: controller,
        hintText: 'Search people',
        clearTooltip: 'Clear search',
        onChanged: onChanged,
        enabled: enabled,
      ),
    ),
  );
}

const _goldenKey = ValueKey('app-search-field-golden');
const _goldenViewport = Size(600, 110);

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

Widget _searchScene(TextEditingController controller, {bool enabled = true}) {
  return SizedBox(
    width: 480,
    child: AppSearchField(
      controller: controller,
      hintText: 'Search people',
      clearTooltip: 'Clear search',
      enabled: enabled,
    ),
  );
}
