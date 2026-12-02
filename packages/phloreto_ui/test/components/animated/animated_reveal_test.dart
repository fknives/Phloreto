import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

const _contentKey = ValueKey('reveal-content');
const _goldenKey = ValueKey('animated-reveal-golden');

void main() {
  testWidgets('Given a hidden reveal When show becomes true Then it reveals', (tester) async {
    await tester.pumpWidget(_harness(show: false));
    expect(find.byKey(_contentKey), findsNothing);

    await tester.pumpWidget(_harness(show: true));
    await tester.pumpAndSettle();

    expect(find.byKey(_contentKey), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a visible reveal When show becomes false Then it hides', (tester) async {
    await tester.pumpWidget(_harness(show: true));
    expect(find.byKey(_contentKey), findsOneWidget);

    await tester.pumpWidget(_harness(show: false));
    await tester.pumpAndSettle();

    expect(find.byKey(_contentKey), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a reveal When it animates Then both axes change', (tester) async {
    for (final axis in Axis.values) {
      await tester.pumpWidget(_harness(show: false, axis: axis));
      expect(find.byKey(_contentKey), findsNothing, reason: '$axis starts hidden');

      await tester.pumpWidget(_harness(show: true, axis: axis));
      await tester.pumpAndSettle();
      expect(find.byKey(_contentKey), findsOneWidget, reason: '$axis reveals');

      await tester.pumpWidget(_harness(show: false, axis: axis));
      await tester.pumpAndSettle();
      expect(find.byKey(_contentKey), findsNothing, reason: '$axis hides');
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Given a reveal When it is toggled repeatedly Then it keeps animating', (tester) async {
    await tester.pumpWidget(_harness(show: false));

    for (var i = 0; i < 3; i++) {
      await tester.pumpWidget(_harness(show: true));
      await tester.pumpAndSettle();
      expect(find.byKey(_contentKey), findsOneWidget, reason: 'reveal #$i');

      await tester.pumpWidget(_harness(show: false));
      await tester.pumpAndSettle();
      expect(find.byKey(_contentKey), findsNothing, reason: 'hide #$i');
    }

    expect(tester.takeException(), isNull);
  });

  testWidgets('Given initiallyShown When the reveal is built Then it renders immediately', (tester) async {
    await tester.pumpWidget(_harness(show: true));

    expect(find.byKey(_contentKey), findsOneWidget);
    expect(tester.getSize(find.byType(AnimatedReveal)).height, 40);
    expect(tester.takeException(), isNull);
  });

testWidgets('Given a reveal mid-animation When it is toggled again Then it survives', (tester) async {
  await tester.pumpWidget(_harness(show: false));

  await tester.pumpWidget(_harness(show: true));
  await tester.pump(const Duration(milliseconds: 80));

  await tester.pumpWidget(_harness(show: false));
  await tester.pump(const Duration(milliseconds: 40));

  await tester.pumpWidget(_harness(show: true));
  await tester.pumpAndSettle();

  expect(find.byKey(_contentKey), findsOneWidget);

  await tester.pumpWidget(_harness(show: false));
  await tester.pumpAndSettle();

  expect(find.byKey(_contentKey), findsNothing);
  expect(tester.takeException(), isNull);
});

  testWidgets('Given childEdgeInsets When the reveal hides Then they collapse with the child', (tester) async {
    await tester.pumpWidget(_harness(show: false, childEdgeInsets: const EdgeInsets.all(8)));
    expect(tester.getSize(find.byType(AnimatedReveal)), Size.zero);

    await tester.pumpWidget(_harness(show: true, childEdgeInsets: const EdgeInsets.all(8)));
    await tester.pumpAndSettle();

    expect(find.byKey(_contentKey), findsOneWidget);
    expect(tester.getSize(find.byType(AnimatedReveal)).height, 56);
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

  testWidgets('Given a reveal mid-animation When rendered Then both axes are captured', (tester) async {
    await _pumpRevealGolden(tester, theme: AppTheme.dark, reveal: true, elapsed: const Duration(milliseconds: 160));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/animated_reveal_mid_animation.png'));
  });

  testWidgets(
    'Given a reveal with childEdgeInsets under the light theme When rendered Then the settled state is captured',
    (tester) async {
      await _pumpRevealGolden(tester, theme: AppTheme.light, reveal: true, childEdgeInsets: const EdgeInsets.all(8));

      await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/animated_reveal_settled_light.png'));
    },
  );
}

Widget _harness({
  required bool show,
  Axis axis = Axis.vertical,
  EdgeInsetsGeometry childEdgeInsets = EdgeInsets.zero,
  Duration duration = const Duration(milliseconds: 200),
}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Center(
        child: AnimatedReveal(
          show: show,
          axis: axis,
          duration: duration,
          childEdgeInsets: childEdgeInsets,
          child: SizedBox(
            key: _contentKey,
            width: 120,
            height: 40,
            child: const ColoredBox(color: Colors.red),
          ),
        ),
      ),
    ),
  );
}

Future<void> _pumpRevealGolden(
  WidgetTester tester, {
  required ThemeData theme,
  required bool reveal,
  Duration elapsed = Duration.zero,
  EdgeInsetsGeometry childEdgeInsets = EdgeInsets.zero,
}) async {
  tester.view.physicalSize = Size(520, 260);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  if (reveal) {
    await tester.pumpWidget(_goldenScene(show: false, theme: theme, childEdgeInsets: childEdgeInsets));
  }
  await tester.pumpWidget(_goldenScene(show: reveal, theme: theme, childEdgeInsets: childEdgeInsets));

  if (elapsed > Duration.zero) {
    await tester.pump(elapsed);
  } else {
    await tester.pumpAndSettle();
  }
}

Widget _goldenScene({
  required bool show,
  required ThemeData theme,
  EdgeInsetsGeometry childEdgeInsets = EdgeInsets.zero,
}) {
  return MaterialApp(
    theme: theme,
    home: RepaintBoundary(
      key: _goldenKey,
      child: ColoredBox(
        color: theme.extension<AppColors>()!.background,
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 24,
            children: [
              _goldenPanel(show: show, axis: Axis.vertical, childEdgeInsets: childEdgeInsets),
              _goldenPanel(show: show, axis: Axis.horizontal, childEdgeInsets: childEdgeInsets),
            ],
          ),
        ),
      ),
    ),
  );
}

Widget _goldenPanel({required bool show, required Axis axis, required EdgeInsetsGeometry childEdgeInsets}) {
  return SizedBox(
    width: 200,
    height: 120,
    child: Center(
      child: AnimatedReveal(
        show: show,
        axis: axis,
        childEdgeInsets: childEdgeInsets,
        child: SizedBox(width: 120, height: 40, child: const ColoredBox(color: Colors.red)),
      ),
    ),
  );
}