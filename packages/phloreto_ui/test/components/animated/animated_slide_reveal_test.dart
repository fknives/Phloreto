import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

const _contentKey = ValueKey('slide-content');
const _goldenKey = ValueKey('animated-slide-reveal-golden');
const _goldenViewport = Size(520, 260);

Alignment _alignmentFor(Offset offset) {
  return switch (offset) {
    const Offset(1, 0) => Alignment.centerRight,
    const Offset(-1, 0) => Alignment.centerLeft,
    const Offset(0, -1) => Alignment.topCenter,
    const Offset(0, 1) => Alignment.bottomCenter,
    _ => Alignment.center,
  };
}

Widget _content({Key? key}) {
  return SizedBox(
    key: key,
    width: 120,
    height: 40,
    child: const ColoredBox(color: Colors.red),
  );
}

Widget _harness({required bool show, Offset offset = const Offset(1, 0)}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: 300,
          height: 200,
          child: ClipRect(
            child: Align(
              alignment: _alignmentFor(offset),
              child: AnimatedSlideReveal(
                show: show,
                offset: offset,
                duration: const Duration(milliseconds: 100),
                child: _content(key: _contentKey),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Widget _goldenPanel({required bool show, required Offset offset, required ThemeData theme}) {
  return SizedBox(
    width: 220,
    height: 100,
    child: ClipRect(
      child: ColoredBox(
        color: theme.extension<AppColors>()!.surface,
        child: Align(
          alignment: _alignmentFor(offset),
          child: AnimatedSlideReveal(
            show: show,
            offset: offset,
            duration: const Duration(milliseconds: 100),
            child: _content(),
          ),
        ),
      ),
    ),
  );
}

Widget _goldenScene({required bool show, required ThemeData theme}) {
  const right = Offset(1, 0);
  const left = Offset(-1, 0);
  const up = Offset(0, -1);
  const down = Offset(0, 1);

  return MaterialApp(
    theme: theme,
    home: RepaintBoundary(
      key: _goldenKey,
      child: ColoredBox(
        color: theme.extension<AppColors>()!.background,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 16,
                children: [
                  _goldenPanel(show: show, offset: right, theme: theme),
                  _goldenPanel(show: show, offset: left, theme: theme),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 16,
                children: [
                  _goldenPanel(show: show, offset: up, theme: theme),
                  _goldenPanel(show: show, offset: down, theme: theme),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> _pumpSlideGolden(
  WidgetTester tester, {
  required ThemeData theme,
  required bool reveal,
  Duration elapsed = Duration.zero,
}) async {
  tester.view.physicalSize = _goldenViewport;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  if (reveal) {
    await tester.pumpWidget(_goldenScene(show: false, theme: theme));
  }
  await tester.pumpWidget(_goldenScene(show: reveal, theme: theme));

  if (elapsed > Duration.zero) {
    await tester.pump(elapsed);
  } else {
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('Given a hidden slide reveal When show becomes true Then it reveals', (tester) async {
    await tester.pumpWidget(_harness(show: false));
    expect(find.byKey(_contentKey), findsNothing);

    await tester.pumpWidget(_harness(show: true));
    await tester.pumpAndSettle();

    expect(find.byKey(_contentKey), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a configured edge When the reveal shows Then it slides in from that edge', (tester) async {
    final directions = <Offset, AxisDirection>{
      const Offset(1, 0): AxisDirection.right,
      const Offset(-1, 0): AxisDirection.left,
      const Offset(0, -1): AxisDirection.up,
      const Offset(0, 1): AxisDirection.down,
    };

    for (final entry in directions.entries) {
      await tester.pumpWidget(_harness(show: false, offset: entry.key));
      await tester.pumpAndSettle();

      await tester.pumpWidget(_harness(show: true, offset: entry.key));
      await tester.pump(const Duration(milliseconds: 50));
      final mid = tester.getTopLeft(find.byKey(_contentKey));

      await tester.pumpAndSettle();
      final settled = tester.getTopLeft(find.byKey(_contentKey));

      final movedOutwards = switch (entry.value) {
        AxisDirection.right => mid.dx > settled.dx,
        AxisDirection.left => mid.dx < settled.dx,
        AxisDirection.up => mid.dy < settled.dy,
        AxisDirection.down => mid.dy > settled.dy,
      };
      expect(movedOutwards, isTrue, reason: 'slides in from ${entry.value.name}');
    }
  });

  testWidgets('Given a visible reveal When it hides Then it stays mounted during exit and unmounts after', (
    tester,
  ) async {
    await tester.pumpWidget(_harness(show: true));
    expect(find.byKey(_contentKey), findsOneWidget);

    await tester.pumpWidget(_harness(show: false));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byKey(_contentKey), findsOneWidget, reason: 'still animating out');

    await tester.pumpAndSettle();
    expect(find.byKey(_contentKey), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a slide reveal mid-animation When it is toggled again Then it survives', (tester) async {
    await tester.pumpWidget(_harness(show: false));

    await tester.pumpWidget(_harness(show: true));
    await tester.pump(const Duration(milliseconds: 40));

    await tester.pumpWidget(_harness(show: false));
    await tester.pump(const Duration(milliseconds: 20));

    await tester.pumpWidget(_harness(show: true));
    await tester.pumpAndSettle();
    expect(find.byKey(_contentKey), findsOneWidget);

    await tester.pumpWidget(_harness(show: false));
    await tester.pumpAndSettle();
    expect(find.byKey(_contentKey), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a running slide reveal When the offset changes Then it follows the new edge', (tester) async {
    await tester.pumpWidget(_harness(show: false, offset: const Offset(1, 0)));

    await tester.pumpWidget(_harness(show: true, offset: const Offset(1, 0)));
    await tester.pump(const Duration(milliseconds: 50));

    await tester.pumpWidget(_harness(show: true, offset: const Offset(0, -1)));
    await tester.pump();

    final mid = tester.getTopLeft(find.byKey(_contentKey));
    await tester.pumpAndSettle();
    final settled = tester.getTopLeft(find.byKey(_contentKey));

    expect(mid.dy, lessThan(settled.dy), reason: 'moves to the new top edge');
    expect(find.byKey(_contentKey), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given disabled animations When the reveal toggles Then it settles without scheduling frames', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await tester.pumpWidget(_harness(show: false));
    await tester.pumpWidget(_harness(show: true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));

    expect(find.byKey(_contentKey), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);

    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.pumpWidget(_harness(show: false));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));

    expect(find.byKey(_contentKey), findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a slide reveal mid-animation When rendered Then all four edges are captured', (tester) async {
    await _pumpSlideGolden(tester, theme: AppTheme.dark, reveal: true, elapsed: const Duration(milliseconds: 50));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/animated_slide_reveal_edges.png'));
  });

  testWidgets('Given a settled slide reveal under the light theme When rendered Then the resting state is captured', (
    tester,
  ) async {
    await _pumpSlideGolden(tester, theme: AppTheme.light, reveal: true);

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/animated_slide_reveal_settled_light.png'));
  });
}
