import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('Given an enabled button When it is tapped Then it reports the press once', (tester) async {
    var presses = 0;

    await pumpUi(tester, AppButton(label: 'Save', onPressed: () => presses++));
    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(presses, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a disabled button When it is built Then the Material button is disabled', (tester) async {
    await pumpUi(tester, const AppButton(label: 'Save'));

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
    expect(button.enabled, isFalse);
  });

  testWidgets(
    'Given a loading button When it is built Then it shows the spinner instead of the icon and ignores taps',
    (tester) async {
      var presses = 0;

      await pumpUi(
        tester,
        AppButton(label: 'Saving', icon: Symbols.sync_rounded, loading: true, onPressed: () => presses++),
      );

      expect(find.byType(PetalSpinner), findsOneWidget);
      expect(find.byIcon(Symbols.sync_rounded), findsNothing);
      expect(find.text('Saving'), findsOneWidget);
      expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);

      await tester.tap(find.byType(FilledButton), warnIfMissed: false);
      await tester.pump();
      expect(presses, 0);
    },
  );

  testWidgets('Given a button When it is built and tapped Then it settles without scheduled frames', (tester) async {
    await pumpUi(tester, AppButton(label: 'Save', onPressed: () {}));
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a loading button When loading ends Then the spinner stops and the button settles', (tester) async {
    await pumpUi(tester, AppButton(label: 'Save', loading: true, onPressed: () {}));
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.binding.hasScheduledFrame, isTrue, reason: 'the spinner keeps animating while loading');

    await pumpUi(tester, AppButton(label: 'Save', onPressed: () {}));
    await tester.pumpAndSettle();

    expect(find.byType(PetalSpinner), findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given reduced motion When a loading button is built Then it does not schedule frames', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await pumpUi(tester, AppButton(label: 'Saving', loading: true, onPressed: () {}));
    await tester.pump();

    expect(find.byType(PetalSpinner), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given an autofocused button When it is built Then the supplied node owns focus', (tester) async {
    final focusNode = FocusNode(debugLabel: 'app-button-autofocus');
    addTearDown(focusNode.dispose);

    await pumpUi(tester, AppButton(label: 'Auto', autofocus: true, focusNode: focusNode, onPressed: () {}));

    expect(focusNode.hasPrimaryFocus, isTrue);
  });

  testWidgets('Given an expanded button When it is built Then it fills the available width', (tester) async {
    await pumpUi(
      tester,
      SizedBox(
        width: 300,
        child: AppButton(label: 'Open folder', expanded: true, onPressed: () {}),
      ),
    );

    final box = tester.widget<SizedBox>(
      find.ancestor(of: find.byType(FilledButton), matching: find.byType(SizedBox)).first,
    );
    expect(box.width, double.infinity);
    expect(tester.getSize(find.byType(FilledButton)).width, 300);
  });

  testWidgets('Given a tooltip When the button is built Then it wraps the message and settles', (tester) async {
    await pumpUi(tester, AppButton(label: 'Open folder', tooltip: 'Pick a folder', onPressed: () {}));
    await tester.pumpAndSettle();

    expect(find.byType(AppTooltip), findsOneWidget);
    expect(find.byTooltip('Pick a folder'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given an icon button When it is used Then it shows the icon and tooltip and reports the press', (
    tester,
  ) async {
    var presses = 0;

    await pumpUi(tester, AppIconButton(icon: Symbols.tune_rounded, tooltip: 'Settings', onPressed: () => presses++));

    expect(find.byType(IconButton), findsOneWidget);
    expect(find.byIcon(Symbols.tune_rounded), findsOneWidget);
    expect(find.byTooltip('Settings'), findsOneWidget);

    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();

    expect(presses, 1);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given every variant under the dark theme When rendered Then the dark palette is captured', (
    tester,
  ) async {
    await _pumpGolden(
      tester,
      theme: AppTheme.dark,
      child: _variantScene(),
      animations: const Duration(milliseconds: 200),
    );

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_button_variants_dark.png'));
  });

  testWidgets('Given every variant under the light theme When rendered Then the light palette is captured', (
    tester,
  ) async {
    await _pumpGolden(
      tester,
      theme: AppTheme.light,
      child: _variantScene(),
      animations: const Duration(milliseconds: 200),
    );

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_button_variants_light.png'));
  });

  testWidgets('Given every button size When rendered Then the size ladder is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _sizeScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_button_sizes.png'));
  });

  testWidgets('Given icon buttons under the dark theme When rendered Then the icon button row is captured', (
    tester,
  ) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _iconButtonScene(), viewport: const Size(420, 140));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_icon_buttons_dark.png'));
  });

  testWidgets('Given hovered, focused, pressed and disabled buttons When rendered Then the states are captured', (
    tester,
  ) async {
    final focusNode = FocusNode(debugLabel: 'app-button-golden-focus');
    addTearDown(focusNode.dispose);
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
    addTearDown(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic);

    await _pumpGolden(
      tester,
      theme: AppTheme.dark,
      child: _stateScene(focusNode: focusNode),
      viewport: const Size(520, 120),
    );

    focusNode.requestFocus();
    await tester.pump();

    final hover = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(hover.removePointer);
    await hover.addPointer(location: Offset.zero);
    await hover.moveTo(tester.getCenter(find.byKey(const ValueKey('golden-hover'))));

    final pressed = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('golden-pressed'))));
    addTearDown(pressed.up);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_button_states_dark.png'));
  });
}

const _goldenKey = ValueKey('app-button-golden');
const _goldenViewport = Size(520, 260);

Future<void> _pumpGolden(
  WidgetTester tester, {
  required ThemeData theme,
  required Widget child,
  Size viewport = _goldenViewport,
  Duration? animations,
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
  if (animations != null) {
    await tester.pump(animations);
  } else {
    await tester.pumpAndSettle();
  }
}

Widget _goldenScene({required ThemeData theme, required Widget child}) {
  return RepaintBoundary(
    key: _goldenKey,
    child: ColoredBox(
      color: theme.extension<AppColors>()!.background,
      child: Center(child: child),
    ),
  );
}

Widget _variantScene() {
  return SizedBox(
    width: 440,
    child: Wrap(
      spacing: 12,
      runSpacing: 12,
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        AppButton(label: 'Start sync', icon: Symbols.sync_rounded, onPressed: () {}),
        AppButton(label: 'Secondary', variant: AppButtonVariant.secondary, onPressed: () {}),
        AppButton(label: 'Ghost', variant: AppButtonVariant.ghost, onPressed: () {}),
        AppButton(label: 'Delete', variant: AppButtonVariant.danger, icon: Symbols.delete_rounded, onPressed: () {}),
        AppButton(
          label: 'Confirm delete',
          variant: AppButtonVariant.dangerFilled,
          icon: Symbols.delete_rounded,
          onPressed: () {},
        ),
        const AppButton(label: 'Disabled'),
        AppButton(label: 'Loading', loading: true, onPressed: () {}),
      ],
    ),
  );
}

Widget _sizeScene() {
  return SizedBox(
    width: 400,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 12,
          children: [
            AppButton(label: 'Apply', size: AppButtonSize.sm, onPressed: () {}),
            AppButton(label: 'Apply', size: AppButtonSize.md, onPressed: () {}),
            AppButton(label: 'Apply', size: AppButtonSize.lg, onPressed: () {}),
            AppButton(
              label: 'Merge…',
              size: AppButtonSize.titleBar,
              variant: AppButtonVariant.secondary,
              icon: Symbols.merge_rounded,
              onPressed: () {},
            ),
          ],
        ),
        AppButton(
          label: 'Select folder…',
          size: AppButtonSize.lg,
          icon: Symbols.folder_open_rounded,
          expanded: true,
          onPressed: () {},
        ),
        AppButton(
          label: 'Delete database',
          variant: AppButtonVariant.danger,
          icon: Symbols.delete_rounded,
          expanded: true,
          onPressed: () {},
        ),
      ],
    ),
  );
}

Widget _iconButtonScene() {
  return Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 8,
    children: [
      AppIconButton(icon: Symbols.arrow_back_rounded, tooltip: 'Back', onPressed: () {}),
      AppIconButton(icon: Symbols.search_rounded, tooltip: 'Search', variant: AppButtonVariant.ghost, onPressed: () {}),
      AppIconButton(icon: Symbols.tune_rounded, tooltip: 'Settings', onPressed: () {}),
      AppIconButton(
        icon: Symbols.delete_rounded,
        tooltip: 'Delete',
        variant: AppButtonVariant.danger,
        onPressed: () {},
      ),
      AppIconButton(
        icon: Symbols.photo_library_rounded,
        tooltip: 'Primary',
        variant: AppButtonVariant.primary,
        onPressed: () {},
      ),
      AppIconButton(
        icon: Symbols.search_rounded,
        tooltip: 'Large icon',
        variant: AppButtonVariant.ghost,
        iconSize: 24,
        onPressed: () {},
      ),
    ],
  );
}

Widget _stateScene({required FocusNode focusNode}) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      AppButton(key: const ValueKey('golden-hover'), label: 'Hover', onPressed: () {}),
      AppButton(label: 'Focus', focusNode: focusNode, onPressed: () {}),
      AppButton(key: const ValueKey('golden-pressed'), label: 'Pressed', onPressed: () {}),
      const AppButton(label: 'Disabled'),
    ],
  );
}

