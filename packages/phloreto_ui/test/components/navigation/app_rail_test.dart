import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../helpers.dart';

const _items = [
  AppRailItem(icon: Symbols.photo_library_rounded, label: 'Photos'),
  AppRailItem(icon: Symbols.group_rounded, label: 'People'),
  AppRailItem(icon: Symbols.sync_rounded, label: 'Sync', badgeLabel: '4'),
  AppRailItem(icon: Symbols.settings_rounded, label: 'Settings'),
];

void main() {
  setUpAll(loadFonts);

  testWidgets('Given an expanded rail When it is built Then labels and badges are visible without tooltips', (
    tester,
  ) async {
    await pumpUi(tester, const AppRail(items: _items, selectedIndex: 0, onSelect: _noopIndex, width: 236));

    expect(find.text('Photos'), findsOneWidget);
    expect(find.text('Sync'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.byTooltip('Photos'), findsNothing);
    expect(find.byTooltip('Sync (4)'), findsNothing);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a compact rail When it is built Then icon-only items expose tooltips', (tester) async {
    await pumpUi(
      tester,
      const AppRail(items: _items, selectedIndex: 0, onSelect: _noopIndex, width: 64, compact: true),
    );

    expect(find.text('Photos'), findsNothing);
    expect(find.text('4'), findsNothing);
    expect(find.byTooltip('Photos'), findsOneWidget);
    expect(find.byTooltip('Sync (4)'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a rail When an item is tapped Then the selected index is reported once', (tester) async {
    var selected = -1;

    await pumpUi(tester, AppRail(items: _items, selectedIndex: 0, onSelect: (index) => selected = index, width: 236));

    await tester.tap(find.text('Sync'));
    await tester.pump();

    expect(selected, 2);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given progress and footer chrome When controls are used Then they respond', (tester) async {
    var themeCycles = 0;
    var languageCycles = 0;

    await pumpUi(
      tester,
      AppRail(
        items: _items,
        selectedIndex: 0,
        onSelect: _noopIndex,
        width: 236,
        progress: 0.5,
        progressLabel: 'Scanning · 50%',
        version: 'v1.4.2',
        themeMode: ThemeMode.dark,
        themeModeLabel: (mode) => 'Theme: ${mode.name}',
        onCycleTheme: () => themeCycles++,
        languageLabel: 'English',
        onCycleLanguage: () => languageCycles++,
      ),
    );

    expect(find.text('v1.4.2'), findsOneWidget);
    expect(find.byTooltip('Scanning · 50%'), findsOneWidget);
    expect(find.byTooltip('Theme: dark'), findsOneWidget);
    expect(find.byTooltip('English'), findsOneWidget);

    await tester.tap(find.byTooltip('Theme: dark'));
    await tester.tap(find.byTooltip('English'));
    await tester.pump();

    expect(themeCycles, 1);
    expect(languageCycles, 1);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a compact rail with chrome When it is built Then the version is hidden and controls remain', (
    tester,
  ) async {
    await pumpUi(
      tester,
      AppRail(
        items: _items,
        selectedIndex: 0,
        onSelect: _noopIndex,
        width: 64,
        compact: true,
        progress: 0.5,
        progressLabel: 'Scanning · 50%',
        version: 'v1.4.2',
        themeMode: ThemeMode.system,
        themeModeLabel: (mode) => 'Theme: ${mode.name}',
        onCycleTheme: _noop,
        languageLabel: 'English',
        onCycleLanguage: _noop,
      ),
    );

    expect(find.text('v1.4.2'), findsNothing);
    expect(find.byTooltip('Scanning · 50%'), findsOneWidget);
    expect(find.byTooltip('Theme: system'), findsOneWidget);
    expect(find.byTooltip('English'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given an expanded rail under the dark theme When rendered Then the dark scene is captured', (
    tester,
  ) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _railScene(AppTheme.dark, compact: false));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_rail_expanded_dark.png'));
  });

  testWidgets('Given an expanded rail under the light theme When rendered Then the light scene is captured', (
    tester,
  ) async {
    await _pumpGolden(tester, theme: AppTheme.light, child: _railScene(AppTheme.light, compact: false));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_rail_expanded_light.png'));
  });

  testWidgets('Given a compact rail under the dark theme When rendered Then the icon-only scene is captured', (
    tester,
  ) async {
    await _pumpGolden(
      tester,
      theme: AppTheme.dark,
      child: _railScene(AppTheme.dark, compact: true),
      viewport: const Size(240, 640),
    );

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_rail_compact_dark.png'));
  });

  testWidgets('Given a compact rail under the light theme When rendered Then the icon-only scene is captured', (
    tester,
  ) async {
    await _pumpGolden(
      tester,
      theme: AppTheme.light,
      child: _railScene(AppTheme.light, compact: true),
      viewport: const Size(240, 640),
    );

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_rail_compact_light.png'));
  });
}

void _noop() {}

void _noopIndex(int _) {}

const _goldenKey = ValueKey('app-rail-golden');
const _goldenViewport = Size(520, 640);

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

Widget _railScene(ThemeData theme, {required bool compact}) {
  return SizedBox(
    height: 560,
    child: AppRail(
      items: _items,
      selectedIndex: 0,
      onSelect: _noopIndex,
      width: compact ? 64 : 236,
      compact: compact,
      progress: 0.62,
      progressLabel: 'Scanning · 62%',
      version: 'v1.4.2',
      themeMode: theme.brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
      themeModeLabel: (mode) => '${mode.name} theme',
      onCycleTheme: _noop,
      languageLabel: 'English',
      onCycleLanguage: _noop,
    ),
  );
}
