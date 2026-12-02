import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../helpers.dart';

AppMergePerson _person(String name) => AppMergePerson(name: name);

void main() {
  setUpAll(loadFonts);

  testWidgets('Given no sources When the preview is built Then it shows only the target', (tester) async {
    await _pump(tester, child: AppMergePreview(target: _person('Alice')));

    expect(find.text('Alice'), findsOneWidget);
    expect(find.byType(AppAvatar), findsOneWidget);
    expect(find.byIcon(Symbols.merge_rounded), findsNothing);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given one source When the preview is built Then it shows its avatar and name', (tester) async {
    await _pump(
      tester,
      child: AppMergePreview(target: _person('Alice'), sources: [_person('Bob')]),
    );

    expect(find.text('Alice'), findsOneWidget);
    expect(find.text('Bob'), findsOneWidget);
    expect(find.byType(AppAvatar), findsNWidgets(2));
    expect(find.byIcon(Symbols.merge_rounded), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given three sources When the preview is built Then it joins their names and shows every avatar', (
    tester,
  ) async {
    await _pump(
      tester,
      child: AppMergePreview(target: _person('Alice'), sources: [_person('Bob'), _person('Carol'), _person('Dave')]),
    );

    expect(find.text('Bob, Carol, Dave'), findsOneWidget);
    expect(find.byType(AppAvatar), findsNWidgets(4));
    expect(find.textContaining('+'), findsNothing);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given four sources When the preview is built Then the extras collapse into a hidden count', (
    tester,
  ) async {
    await _pump(
      tester,
      child: AppMergePreview(
        target: _person('Alice'),
        sources: [_person('Bob'), _person('Carol'), _person('Dave'), _person('Erin')],
      ),
    );

    expect(find.text('Bob, Carol, Dave, Erin'), findsOneWidget);
    expect(find.byType(AppAvatar), findsNWidgets(3));
    expect(find.text('+2'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given more than two hidden sources When the preview is built Then it counts every hidden source', (
    tester,
  ) async {
    final sources = [for (var index = 0; index < 10; index++) _person('Person $index')];

    await _pump(
      tester,
      child: AppMergePreview(target: _person('Alice'), sources: sources),
    );

    expect(find.byType(AppAvatar), findsNWidgets(3));
    expect(find.text('+8'), findsOneWidget);
    expect(find.text(sources.map((person) => person.name).join(', ')), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given with or without sources When the preview is built Then the target stays left-aligned', (
    tester,
  ) async {
    await _pump(tester, child: AppMergePreview(target: _person('Alice')));
    final withoutSources = tester.getTopLeft(find.byType(AppAvatar)).dx;

    await _pump(
      tester,
      child: AppMergePreview(target: _person('Alice'), sources: [_person('Bob')]),
    );
    final withSources = tester.getTopLeft(find.byType(AppAvatar).first).dx;

    expect(withoutSources, closeTo(withSources, 0.5));

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given long names at a narrow width When the preview is built Then they wrap', (tester) async {
    await _pump(
      tester,
      width: 320,
      child: AppMergePreview(
        target: _person('Alexandria Montgomery'),
        sources: [_person('Bartholomew Fitzgerald'), _person('Cunningham'), _person('Devereux')],
      ),
    );

    expect(find.text('Bartholomew Fitzgerald, Cunningham, Devereux'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('Given no sources under the dark theme When rendered Then the target scene is captured', (tester) async {
    await _pumpGolden(
      tester,
      theme: AppTheme.dark,
      child: _preview(target: 'Alice'),
    );

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_merge_preview_target_dark.png'));
  });

  testWidgets('Given one source When rendered Then the single source scene is captured', (tester) async {
    await _pumpGolden(
      tester,
      theme: AppTheme.dark,
      child: _preview(target: 'Alice', sources: ['Bob']),
    );

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_merge_preview_single_dark.png'));
  });

  testWidgets('Given extra sources When rendered Then the hidden count scene is captured', (tester) async {
    await _pumpGolden(
      tester,
      theme: AppTheme.dark,
      child: _preview(target: 'Alice', sources: ['Bob', 'Carol', 'Dave', 'Erin', 'Frank', 'Grace']),
    );

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_merge_preview_count_dark.png'));
  });

  testWidgets('Given three sources under the light theme When rendered Then the sources scene is captured', (
    tester,
  ) async {
    await _pumpGolden(
      tester,
      theme: AppTheme.light,
      child: _preview(target: 'Alice', sources: ['Bob', 'Carol', 'Dave']),
    );

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_merge_preview_sources_light.png'));
  });
}

Future<void> _pump(WidgetTester tester, {required Widget child, double width = 640}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: Center(
          child: SizedBox(width: width, child: child),
        ),
      ),
    ),
  );
}

const _goldenKey = ValueKey('app-merge-preview-golden');
const _goldenViewport = Size(680, 220);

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
        child: Center(child: SizedBox(width: 620, child: child)),
      ),
    ),
  );
}

Widget _preview({required String target, List<String> sources = const []}) {
  return AppMergePreview(target: _person(target), sources: [for (final source in sources) _person(source)]);
}
