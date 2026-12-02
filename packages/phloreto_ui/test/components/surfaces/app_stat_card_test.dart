import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('Given a label, value and description When the card is built Then every line is rendered', (
    tester,
  ) async {
    await pumpUi(
      tester,
      const AppStatCard(label: 'Library size', value: '12.4 MB', description: 'Stored on this device'),
    );

    expect(find.text('Library size'), findsOneWidget);
    expect(find.text('12.4 MB'), findsOneWidget);
    expect(find.text('Stored on this device'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a tooltip When the card is built Then the info affordance exposes the explanation', (
    tester,
  ) async {
    await pumpUi(
      tester,
      const AppStatCard(label: 'Database', value: '12.4 MB', tooltip: 'Stored in the database file.'),
    );

    expect(find.byIcon(AppIcons.info), findsOneWidget);
    expect(find.byTooltip('Stored in the database file.'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given no tooltip When the card is built Then no info affordance is rendered', (tester) async {
    await pumpUi(tester, const AppStatCard(label: 'Library size', value: '12.4 MB'));

    expect(find.byIcon(AppIcons.info), findsNothing);
    expect(find.byType(Tooltip), findsNothing);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given long content in a narrow card When it is built Then it wraps without overflowing', (tester) async {
    await pumpUi(
      tester,
      const SizedBox(
        width: 180,
        child: AppStatCard(
          label: 'Total library size on disk',
          value: '128.4 MB',
          description: 'Includes originals, previews and the database file',
          tooltip: 'Measured after the last completed scan.',
        ),
      ),
    );

    expect(tester.getSize(find.byType(AppStatCard)).width, 180);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a stat card under the dark theme When rendered Then the dark variants are captured', (
    tester,
  ) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _variantScene(AppTheme.dark));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_stat_card_variants_dark.png'));
  });

  testWidgets('Given a stat card under the light theme When rendered Then the light variants are captured', (
    tester,
  ) async {
    await _pumpGolden(tester, theme: AppTheme.light, child: _variantScene(AppTheme.light));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_stat_card_variants_light.png'));
  });

  testWidgets('Given narrow stat cards When rendered Then the wrapped layout is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _narrowScene(), viewport: const Size(260, 280));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_stat_card_narrow_dark.png'));
  });
}

const _goldenKey = ValueKey('app-stat-card-golden');
const _goldenViewport = Size(560, 320);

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
  return SizedBox(
    width: 500,
    child: Wrap(
      spacing: 12,
      runSpacing: 12,
      alignment: WrapAlignment.center,
      children: [
        const SizedBox(
          width: 220,
          child: AppStatCard(label: 'Photos', value: '1,284'),
        ),
        const SizedBox(
          width: 220,
          child: AppStatCard(label: 'Library size', value: '12.4 MB', description: 'Stored on this device'),
        ),
        const SizedBox(
          width: 220,
          child: AppStatCard(label: 'Database', value: '8.2 MB', tooltip: 'Stored in the database file.'),
        ),
        const SizedBox(
          width: 220,
          child: AppStatCard(
            label: 'Largest library folder',
            value: '128.4 MB',
            description: 'Includes originals, previews and the database file',
            tooltip: 'Measured after the last completed scan.',
          ),
        ),
      ],
    ),
  );
}

Widget _narrowScene() {
  return const SizedBox(
    width: 220,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        AppStatCard(
          label: 'Total library size on disk',
          value: '128.4 MB',
          description: 'Includes originals, previews and the database file',
          tooltip: 'Measured after the last completed scan.',
        ),
        AppStatCard(label: 'People', value: '42', description: 'Named and unnamed'),
      ],
    ),
  );
}
