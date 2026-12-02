import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('Given a named person card When it is tapped Then it shows the name and calls onTap', (tester) async {
    var tapped = 0;
    await pumpUi(tester, AppPersonCard(name: 'Alice', onTap: () => tapped++));

    expect(find.text('Alice'), findsOneWidget);
    expect(find.byType(AppAvatar), findsOneWidget);
    expect(find.byTooltip('Alice'), findsOneWidget);

    await tester.tap(find.byType(AppPersonCard));
    await tester.pump();
    expect(tapped, 1);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given an unnamed card with a fallback label When it is built Then it shows the fallback', (
    tester,
  ) async {
    await pumpUi(tester, AppPersonCard(name: '   ', unnamedLabel: 'Unnamed', onTap: () {}));

    expect(find.text('Unnamed'), findsOneWidget);
    expect(find.text('?'), findsOneWidget);
    expect(find.byTooltip('Unnamed'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a pinned card When it is built Then it shows the pin marker', (tester) async {
    await pumpUi(tester, AppPersonCard(name: 'Alice', isPinned: true, onTap: () {}));

    expect(find.byIcon(AppIcons.pushPin), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a long name in a narrow card When it is built Then it does not overflow', (tester) async {
    const name = 'Alexandria Montgomery Fitzwilliam';

    await pumpUi(
      tester,
      const SizedBox(
        width: 110,
        child: AppPersonCard(name: name, onTap: _noop),
      ),
    );

    expect(find.text(name), findsOneWidget);
    expect(tester.getSize(find.byType(AppPersonCard)).width, 110);
    expect(tester.takeException(), isNull);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('Given person cards under the dark theme When rendered Then the dark variants are captured', (
    tester,
  ) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _variantScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_person_card_variants_dark.png'));
  });

  testWidgets('Given person cards under the light theme When rendered Then the light variants are captured', (
    tester,
  ) async {
    await _pumpGolden(tester, theme: AppTheme.light, child: _variantScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_person_card_variants_light.png'));
  });

  testWidgets('Given narrow person cards When rendered Then the compact scene is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _narrowScene(), viewport: const Size(340, 180));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_person_card_narrow_dark.png'));
  });
}

void _noop() {}

const _goldenKey = ValueKey('app-person-card-golden');
const _goldenViewport = Size(520, 260);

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
  return SizedBox(
    width: 460,
    child: Wrap(
      spacing: 12,
      runSpacing: 12,
      alignment: WrapAlignment.center,
      children: const [
        SizedBox(
          width: 200,
          child: AppPersonCard(name: 'Alice', onTap: _noop),
        ),
        SizedBox(
          width: 200,
          child: AppPersonCard(name: 'Bob', isPinned: true, onTap: _noop),
        ),
        SizedBox(
          width: 200,
          child: AppPersonCard(name: '  ', unnamedLabel: 'Unnamed', onTap: _noop),
        ),
        SizedBox(
          width: 200,
          child: AppPersonCard(name: 'Alexandria Montgomery', onTap: _noop),
        ),
      ],
    ),
  );
}

Widget _narrowScene() {
  return const SizedBox(
    width: 300,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        SizedBox(
          width: 130,
          child: AppPersonCard(name: 'Alice', isPinned: true, onTap: _noop),
        ),
        SizedBox(
          width: 130,
          child: AppPersonCard(name: 'Alexandria Montgomery', onTap: _noop),
        ),
      ],
    ),
  );
}
