import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('Given an info tone When the message is built Then it renders the info tone', (tester) async {
    await _pump(tester, const AppInlineMessage(message: 'Merge keeps the target name.', visible: true));

    expect(find.text('Merge keeps the target name.'), findsOneWidget);
    expect(find.byIcon(Symbols.info_rounded), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a success tone When the message is built Then it renders the success tone', (tester) async {
    await _pump(
      tester,
      const AppInlineMessage(message: 'Face moved to Alice.', tone: AppInlineMessageTone.success, visible: true),
    );

    expect(find.text('Face moved to Alice.'), findsOneWidget);
    expect(find.byIcon(Symbols.check_circle_rounded), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a danger tone When the message is built Then it renders the danger tone', (tester) async {
    await _pump(
      tester,
      const AppInlineMessage(
        message: 'Could not merge these people.',
        tone: AppInlineMessageTone.danger,
        visible: true,
      ),
    );

    expect(find.text('Could not merge these people.'), findsOneWidget);
    expect(find.byIcon(Symbols.error_rounded), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a warning tone When the message is built Then it renders the warning tone', (tester) async {
    await _pump(
      tester,
      const AppInlineMessage(message: 'Grouping settings changed.', tone: AppInlineMessageTone.warning, visible: true),
    );

    expect(find.text('Grouping settings changed.'), findsOneWidget);
    expect(find.byIcon(Symbols.warning_rounded), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given actions When the message is built Then they render after the message', (tester) async {
    await _pump(
      tester,
      AppInlineMessage(
        message: 'Grouping settings changed.',
        tone: AppInlineMessageTone.warning,
        actions: [AppButton(label: 'Apply', size: AppButtonSize.sm, onPressed: _noop)],
        visible: true,
      ),
    );

    expect(find.text('Grouping settings changed.'), findsOneWidget);
    expect(find.text('Apply'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given showIcon is false When the message is built Then it hides the icon', (tester) async {
    await _pump(tester, const AppInlineMessage(message: 'No icon here.', showIcon: false, visible: true));

    expect(find.text('No icon here.'), findsOneWidget);
    expect(find.byIcon(AppIcons.info), findsNothing);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a custom icon When the message is built Then it uses that icon', (tester) async {
    await _pump(tester, const AppInlineMessage(message: 'Pinned', icon: Symbols.push_pin_rounded, visible: true));

    expect(find.byIcon(Symbols.push_pin_rounded), findsOneWidget);
    expect(find.byIcon(Symbols.info_rounded), findsNothing);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given visible is false When the message is built Then it starts hidden', (tester) async {
    const message = 'Not shown yet.';
    await _pump(tester, const AppInlineMessage(message: message, visible: false));

    expect(find.text(message), findsNothing);
    expect(tester.getSize(find.byType(AppInlineMessage)).height, 0);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a hidden message When visibility toggles Then it animates both ways', (tester) async {
    const message = 'Saved.';
    Widget build(bool visible) =>
        AppInlineMessage(message: message, visible: visible, duration: const Duration(milliseconds: 100));

    await _pump(tester, build(false));
    expect(find.text(message), findsNothing);
    expect(tester.getSize(find.byType(AppInlineMessage)).height, 0);

    await _pump(tester, build(true));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text(message), findsOneWidget);
    final midHeight = tester.getSize(find.byType(AppInlineMessage)).height;

    await tester.pumpAndSettle();
    final fullHeight = tester.getSize(find.byType(AppInlineMessage)).height;
    expect(fullHeight, greaterThan(0));
    expect(midHeight, lessThan(fullHeight));

    await _pump(tester, build(false));
    await tester.pumpAndSettle();
    expect(find.text(message), findsNothing);
    expect(tester.getSize(find.byType(AppInlineMessage)).height, 0);

    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given childPadding When the message animates Then its height includes the padding', (tester) async {
    const message = 'Padded message.';
    Widget build({required bool visible, EdgeInsetsGeometry padding = EdgeInsets.zero}) =>
        AppInlineMessage(message: message, visible: visible, childPadding: padding);

    await _pump(tester, build(visible: true));
    await tester.pumpAndSettle();
    final baseHeight = tester.getSize(find.byType(AppInlineMessage)).height;

    await _pump(tester, build(visible: true, padding: const EdgeInsets.only(top: 8)));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(AppInlineMessage)).height, closeTo(baseHeight + 8, 0.5));

    await _pump(tester, build(visible: false, padding: const EdgeInsets.only(top: 8)));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(AppInlineMessage)).height, 0);

    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given messages under the dark theme When rendered Then the dark tones are captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _toneScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_inline_message_tones_dark.png'));
  });

  testWidgets('Given messages under the light theme When rendered Then the light tones are captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.light, child: _toneScene());

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_inline_message_tones_light.png'));
  });

  testWidgets('Given actions and an icon-free message When rendered Then the action scene is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _actionScene(), viewport: const Size(600, 240));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_inline_message_actions_dark.png'));
  });
}

Future<void> _pump(WidgetTester tester, Widget child) {
  return pumpUi(tester, SizedBox(width: 420, child: child));
}

void _noop() {}

const _goldenKey = ValueKey('app-inline-message-golden');
const _goldenViewport = Size(600, 360);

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

Widget _toneScene() {
  return const SizedBox(
    width: 540,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 10,
      children: [
        AppInlineMessage(message: 'Merge keeps the target name.', visible: true),
        AppInlineMessage(message: 'Face moved to Alice.', tone: AppInlineMessageTone.success, visible: true),
        AppInlineMessage(message: 'Grouping settings changed.', tone: AppInlineMessageTone.warning, visible: true),
        AppInlineMessage(message: 'Could not merge these people.', tone: AppInlineMessageTone.danger, visible: true),
      ],
    ),
  );
}

Widget _actionScene() {
  return SizedBox(
    width: 540,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 10,
      children: [
        AppInlineMessage(
          message: 'Grouping settings changed.',
          tone: AppInlineMessageTone.warning,
          actions: [AppButton(label: 'Apply', size: AppButtonSize.sm, onPressed: _noop)],
          visible: true,
        ),
        const AppInlineMessage(message: 'Icon-free notice for dense layouts.', showIcon: false, visible: true),
      ],
    ),
  );
}
