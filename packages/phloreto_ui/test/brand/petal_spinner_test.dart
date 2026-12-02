import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

void main() {
  testWidgets('Given a petal spinner When it is built Then it creates an animated custom-painted spinner', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(body: Center(child: PetalSpinner(size: 32))),
      ),
    );
    await tester.pump();

    expect(find.byType(PetalSpinner), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
    expect(tester.binding.hasScheduledFrame, isTrue);

    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given scaleWithText When the text scale changes Then the spinner size scales', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  PetalSpinner(key: ValueKey('scaled'), size: 16, scaleWithText: true, semanticLabel: 'Scaled'),
                  PetalSpinner(key: ValueKey('fixed'), size: 16, semanticLabel: 'Fixed'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final scaledPaint = find.descendant(of: find.byKey(const ValueKey('scaled')), matching: find.byType(CustomPaint));
    final fixedPaint = find.descendant(of: find.byKey(const ValueKey('fixed')), matching: find.byType(CustomPaint));
    expect(tester.getSize(scaledPaint), const Size.square(32));
    expect(tester.getSize(fixedPaint), const Size.square(16));
  });

  testWidgets('Given disabled animations When the spinner is built Then it does not schedule animation frames', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(body: Center(child: PetalSpinner(size: 32))),
        ),
      ),
    );
    await tester.pump();

    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a petal spinner When rendered Then the three petals and orbit are captured', (tester) async {
    tester.view.physicalSize = _goldenViewport;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: _goldenScene(const PetalSpinner(size: 96))));
    await tester.pump(Duration(milliseconds: 200));

    await expectLater(
      find.byKey(const ValueKey('petal-spinner-golden')),
      matchesGoldenFile('goldens/petal_spinner_200ms.png'),
    );

    await tester.pump(Duration(milliseconds: 100));

    await expectLater(
      find.byKey(const ValueKey('petal-spinner-golden')),
      matchesGoldenFile('goldens/petal_spinner_300ms.png'),
    );
  });

  testWidgets('Given a tinted petal spinner When rendered Then the monochrome petals are captured', (tester) async {
    tester.view.physicalSize = _goldenViewport;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: _goldenScene(const PetalSpinner.tint(color: Colors.red, size: 96)),
      ),
    );
    await tester.pump(Duration(milliseconds: 200));

    await expectLater(
      find.byKey(const ValueKey('petal-spinner-golden')),
      matchesGoldenFile('goldens/petal_spinner_tint.png'),
    );
  });

  testWidgets('Given the same spinner is retinted When rendered Then before and after frames are captured', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(268, 140);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final spinnerKey = GlobalKey(debugLabel: 'retinted-spinner');
    Widget app(Color color) {
      return MaterialApp(
        theme: AppTheme.dark,
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(body: Center(child: _captureScene(spinnerKey, color))),
        ),
      );
    }

    await tester.pumpWidget(app(Colors.red));
    await tester.pumpAndSettle();
    final before = await _captureSpinner(tester);

    await tester.pumpWidget(app(Colors.green));
    await tester.pumpAndSettle();
    final after = await _captureSpinner(tester);

    addTearDown(before.dispose);
    addTearDown(after.dispose);

    await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: _beforeAfterScene(before, after)));
    await tester.pumpAndSettle();

    await expectLater(
      find.byKey(const ValueKey('petal-spinner-golden')),
      matchesGoldenFile('goldens/petal_spinner_tint_before_after.png'),
    );
  });

  testWidgets('Given an inherited petal spinner When rendered Then the ambient icon color is captured', (tester) async {
    tester.view.physicalSize = _goldenViewport;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: _goldenScene(
          const IconTheme(
            data: IconThemeData(color: Colors.green),
            child: PetalSpinner.inherit(size: 96),
          ),
        ),
      ),
    );
    await tester.pump(Duration(milliseconds: 200));

    await expectLater(
      find.byKey(const ValueKey('petal-spinner-golden')),
      matchesGoldenFile('goldens/petal_spinner_inherit.png'),
    );
  });
}

const _goldenViewport = Size(160, 160);
const _captureSize = 120.0;

Future<ui.Image> _captureSpinner(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('petal-spinner-capture')));
  final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 1));
  return image!;
}

Widget _captureScene(GlobalKey spinnerKey, Color color) {
  return RepaintBoundary(
    key: const ValueKey('petal-spinner-capture'),
    child: SizedBox.square(
      dimension: _captureSize,
      child: ColoredBox(
        color: const Color(0xFF101010),
        child: Center(
          child: PetalSpinner.tint(key: spinnerKey, color: color, size: 96),
        ),
      ),
    ),
  );
}

Widget _beforeAfterScene(ui.Image before, ui.Image after) {
  return RepaintBoundary(
    key: const ValueKey('petal-spinner-golden'),
    child: ColoredBox(
      color: const Color(0xFF101010),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            RawImage(image: before, width: _captureSize, height: _captureSize, filterQuality: FilterQuality.none),
            RawImage(image: after, width: _captureSize, height: _captureSize, filterQuality: FilterQuality.none),
          ],
        ),
      ),
    ),
  );
}

Widget _goldenScene(Widget spinner) {
  return RepaintBoundary(
    key: const ValueKey('petal-spinner-golden'),
    child: ColoredBox(
      color: Color(0xFF101010),
      child: Center(child: spinner),
    ),
  );
}
