import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('Given an error state without actions When it is built Then it shows the title and message only', (
    tester,
  ) async {
    await pumpUi(tester, const AppErrorState(title: 'Something failed', message: 'Try again later.'));

    expect(find.text('Something failed'), findsOneWidget);
    expect(find.text('Try again later.'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a stacked error state with actions When they are tapped Then the callbacks run', (tester) async {
    var retries = 0;
    var secondaryTaps = 0;

    await pumpUi(
      tester,
      AppErrorState(
        title: 'Something failed',
        message: 'Try again later.',
        onRetry: () => retries++,
        retryLabel: 'Retry',
        secondary: AppButton(label: 'Dismiss', variant: AppButtonVariant.ghost, onPressed: () => secondaryTaps++),
      ),
    );

    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.tap(find.text('Dismiss'));
    await tester.pump();

    expect(retries, 1);
    expect(secondaryTaps, 1);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given an inline error state When it is built Then it shows the inline content and actions', (
    tester,
  ) async {
    var retries = 0;

    await pumpUi(
      tester,
      AppErrorState.inline(
        title: 'Could not load',
        message: 'Check the folder.',
        onRetry: () => retries++,
        retryLabel: 'Retry',
        secondary: AppButton(label: 'Back', onPressed: _noop),
      ),
    );

    expect(find.text('Could not load'), findsOneWidget);
    expect(find.text('Check the folder.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);
    expect(retries, 0);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(retries, 1);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  test('Given a retry action without a label When the state is constructed Then it is rejected', () {
    expect(() => AppErrorState(title: 'Failed', message: 'Try again.', onRetry: _noop), throwsAssertionError);
  });

  testWidgets('Given a stacked error state under the dark theme When rendered Then the plain scene is captured', (
    tester,
  ) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _stackedScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_error_state_stacked_dark.png'));
  });

  testWidgets('Given a stacked error state with actions When rendered Then the actions scene is captured', (
    tester,
  ) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _stackedActionsScene(), viewport: const Size(560, 360));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_error_state_actions_dark.png'));
  });

  testWidgets('Given an inline error state under the dark theme When rendered Then the dark scene is captured', (
    tester,
  ) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _inlineScene(), viewport: const Size(560, 240));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_error_state_inline_dark.png'));
  });

  testWidgets('Given an inline error state under the light theme When rendered Then the light scene is captured', (
    tester,
  ) async {
    await _pumpGolden(tester, theme: AppTheme.light, child: _inlineScene(), viewport: const Size(560, 240));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_error_state_inline_light.png'));
  });
}

void _noop() {}

const _goldenKey = ValueKey('app-error-state-golden');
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

Widget _stackedScene() {
  return const AppErrorState(
    title: 'Could not open the library',
    message: 'The folder may have moved or its permissions may have changed.',
  );
}

Widget _stackedActionsScene() {
  return AppErrorState(
    title: 'Could not open the library',
    message: 'The folder may have moved or its permissions may have changed.',
    onRetry: _noop,
    retryLabel: 'Try again',
    secondary: AppButton(label: 'Choose folder…', variant: AppButtonVariant.ghost, onPressed: _noop),
  );
}

Widget _inlineScene() {
  return AppErrorState.inline(
    title: 'Could not load this photo',
    message: 'The file may have been deleted.',
    onRetry: _noop,
    retryLabel: 'Retry',
    secondary: AppButton(label: 'Back', variant: AppButtonVariant.ghost, onPressed: _noop),
  );
}
