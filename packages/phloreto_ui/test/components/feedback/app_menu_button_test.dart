import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('Given a menu button When it opens and an item is selected Then it invokes that action', (tester) async {
    final controller = MenuController();
    var selected = false;

    await pumpUi(
      tester,
      AppMenuButton(
        controller: controller,
        tooltip: 'Face actions',
        items: [AppMenuItem(label: 'Reassign face…', icon: AppIcons.merge, onSelected: () => selected = true)],
      ),
    );

    await tester.tap(find.byTooltip('Face actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reassign face…'));
    await tester.pumpAndSettle();

    expect(selected, isTrue);
    expect(controller.isOpen, isFalse);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a disabled item When it is selected Then it does not invoke its action', (tester) async {
    final controller = MenuController();
    var selected = false;

    await pumpUi(
      tester,
      AppMenuButton(
        controller: controller,
        tooltip: 'Face actions',
        items: [
          AppMenuItem(
            label: 'Set as avatar',
            icon: AppIcons.checkCircle,
            enabled: false,
            onSelected: () => selected = true,
          ),
        ],
      ),
    );

    await tester.tap(find.byTooltip('Face actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set as avatar'));
    await tester.pumpAndSettle();

    expect(selected, isFalse);

    controller.close();
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given keyboard opening When the menu opens Then the first enabled item is focused', (tester) async {
    final controller = MenuController();
    var avatarSelected = false;
    var reassignSelected = false;

    await pumpUi(
      tester,
      AppMenuButton(
        controller: controller,
        tooltip: 'Face actions',
        items: [
          AppMenuItem(
            label: 'Set as avatar',
            icon: AppIcons.checkCircle,
            enabled: false,
            onSelected: () => avatarSelected = true,
          ),
          AppMenuItem(label: 'Reassign face…', icon: AppIcons.merge, onSelected: () => reassignSelected = true),
        ],
      ),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(controller.isOpen, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(reassignSelected, isTrue);
    expect(avatarSelected, isFalse);
    expect(controller.isOpen, isFalse);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a keyboard-opened menu When Tab is pressed Then focus moves between items', (tester) async {
    final controller = MenuController();
    var selected = '';

    await pumpUi(
      tester,
      AppMenuButton(
        controller: controller,
        tooltip: 'Face actions',
        items: [
          AppMenuItem(label: 'Set as avatar', icon: AppIcons.checkCircle, onSelected: () => selected = 'avatar'),
          AppMenuItem(label: 'Reassign face…', icon: AppIcons.merge, onSelected: () => selected = 'reassign'),
          AppMenuItem(label: 'See person images', icon: AppIcons.search, onSelected: () => selected = 'images'),
        ],
      ),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(selected, 'reassign');
    expect(controller.isOpen, isFalse);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given mouse opening When an item is hovered Then focus stays out of the menu', (tester) async {
    final controller = MenuController();
    var selected = false;

    await pumpUi(
      tester,
      AppMenuButton(
        controller: controller,
        tooltip: 'Face actions',
        items: [AppMenuItem(label: 'Reassign face…', icon: AppIcons.merge, onSelected: () => selected = true)],
      ),
    );

    final center = tester.getCenter(find.byTooltip('Face actions'));
    final gesture = await tester.startGesture(center, kind: PointerDeviceKind.mouse);
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(controller.isOpen, isTrue);

    await gesture.moveTo(tester.getCenter(find.text('Reassign face…')));
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(selected, isFalse);

    controller.close();
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a keyboard-opened menu When it closes Then focus returns to the dots', (tester) async {
    final controller = MenuController();

    await pumpUi(
      tester,
      AppMenuButton(
        controller: controller,
        tooltip: 'Face actions',
        items: [AppMenuItem(label: 'Reassign face…', icon: AppIcons.merge, onSelected: _noop)],
      ),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(controller.isOpen, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(controller.isOpen, isFalse);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(controller.isOpen, isTrue);

    controller.close();
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a menu button under the dark theme When rendered Then the closed dark scene is captured', (
    tester,
  ) async {
    final controller = MenuController();
    addTearDown(controller.close);

    await _pumpGolden(tester, theme: AppTheme.dark, child: _menu(controller));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_menu_button_closed_dark.png'));
  });

  testWidgets('Given a menu button under the light theme When rendered Then the closed light scene is captured', (
    tester,
  ) async {
    final controller = MenuController();
    addTearDown(controller.close);

    await _pumpGolden(tester, theme: AppTheme.light, child: _menu(controller));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_menu_button_closed_light.png'));
  });

  testWidgets('Given an open menu When rendered Then the open menu scene is captured', (tester) async {
    final controller = MenuController();
    addTearDown(controller.close);

    await _pumpGolden(tester, theme: AppTheme.dark, child: _menu(controller));
    await tester.tap(find.byTooltip('Actions'));
    await tester.pumpAndSettle();

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_menu_button_open_dark.png'));
  });
}

void _noop() {}

const _goldenKey = ValueKey('app-menu-button-golden');
const _goldenViewport = Size(480, 320);

Future<void> _pumpGolden(WidgetTester tester, {required ThemeData theme, required Widget child}) async {
  tester.view.physicalSize = _goldenViewport;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      builder: (context, app) => RepaintBoundary(
        key: _goldenKey,
        child: ColoredBox(color: theme.extension<AppColors>()!.background, child: app!),
      ),
      home: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(child: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Widget _menu(MenuController controller) {
  return AppMenuButton(
    controller: controller,
    tooltip: 'Actions',
    items: [
      AppMenuItem(label: 'Set as avatar', icon: AppIcons.checkCircle, onSelected: _noop),
      AppMenuItem(label: 'Reassign face…', icon: AppIcons.merge, onSelected: _noop),
      AppMenuItem(label: 'See person images', icon: AppIcons.search, onSelected: _noop),
    ],
  );
}
