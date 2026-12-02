import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/features/viewer/widgets/viewer_stage.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

void main() {
  void setSize(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('does not build the side view while hidden', (tester) async {
    setSize(tester, const Size(1280, 800));
    var builds = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: ViewerStage(
            image: const Text('image'),
            sideView: (context) {
              builds++;
              return const Text('side');
            },
            sideViewVisible: false,
            onCloseSideView: () {},
          ),
        ),
      ),
    );

    expect(find.text('image'), findsOneWidget);
    expect(find.text('side'), findsNothing);
    expect(builds, 0);
  });

  testWidgets('builds the side view when expanded and visible', (tester) async {
    setSize(tester, const Size(1280, 800));
    var builds = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: ViewerStage(
            image: const Text('image'),
            sideView: (context) {
              builds++;
              return const Text('side');
            },
            sideViewVisible: true,
            onCloseSideView: () {},
          ),
        ),
      ),
    );

    expect(find.text('side'), findsOneWidget);
    expect(builds, 1);
  });

  testWidgets('compact visible side view closes by scrim', (tester) async {
    setSize(tester, const Size(720, 900));
    var closed = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: ViewerStage(
            image: const Text('image'),
            sideView: (context) => const Text('side'),
            sideViewVisible: true,
            onCloseSideView: () => closed = true,
          ),
        ),
      ),
    );

    expect(find.text('side'), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    expect(closed, isTrue);
  });

  testWidgets('compact side view slides in from the right and out again', (tester) async {
    setSize(tester, const Size(720, 900));
    var builds = 0;

    Widget build(bool visible) {
      return MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: ViewerStage(
            image: const Text('image'),
            sideView: (context) {
              builds++;
              return const Text('side');
            },
            sideViewVisible: visible,
            onCloseSideView: () {},
          ),
        ),
      );
    }

    await tester.pumpWidget(build(false));
    expect(find.text('side'), findsNothing);
    expect(builds, 0);

    await tester.pumpWidget(build(true));
    await tester.pump(const Duration(milliseconds: 90));
    final midLeft = tester.getTopLeft(find.text('side')).dx;
    await tester.pumpAndSettle();
    final settledLeft = tester.getTopLeft(find.text('side')).dx;
    expect(midLeft, greaterThan(settledLeft), reason: 'the panel starts off-screen to the right');

    await tester.pumpWidget(build(false));
    await tester.pump(const Duration(milliseconds: 90));
    expect(find.text('side'), findsOneWidget, reason: 'the panel stays mounted while sliding out');
    await tester.pumpAndSettle();
    expect(find.text('side'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
