import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('Given leading, title and trailing slots When the row is built Then it reports hover and tap', (
    tester,
  ) async {
    var hovered = false;
    var tapped = false;

    await pumpUi(
      tester,
      SizedBox(
        width: 320,
        child: AppMediaRow(
          leading: const AppAvatar(placeholder: 'A', size: 32),
          title: const Text('Alice'),
          trailing: const AppBadge(label: '3'),
          onTap: () => tapped = true,
          onHighlightChanged: (value) => hovered = value,
        ),
      ),
    );

    expect(find.text('Alice'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);

    await gesture.moveTo(tester.getCenter(find.byType(AppMediaRow)));
    await tester.pump();
    expect(hovered, isTrue);

    await gesture.moveTo(const Offset(2, 2));
    await tester.pump();
    expect(hovered, isFalse);

    await tester.tap(find.text('Alice'));
    await tester.pump();
    expect(tapped, isTrue);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a focused row When focus moves Then the row reports focus and blur', (tester) async {
    final trailingFocus = FocusNode(debugLabel: 'trailing');
    addTearDown(trailingFocus.dispose);
    var highlighted = false;

    await pumpUi(
      tester,
      SizedBox(
        width: 320,
        child: AppMediaRow(
          leading: const AppAvatar(placeholder: 'A', size: 32),
          title: const Text('Alice'),
          trailing: IconButton(focusNode: trailingFocus, onPressed: () {}, icon: const Icon(Icons.more_horiz)),
          onTap: _noop,
          onHighlightChanged: (value) => highlighted = value,
        ),
      ),
    );

    final rowInkWell = tester.widget<InkWell>(
      find.descendant(of: find.byType(AppMediaRow), matching: find.byType(InkWell)).first,
    );
    rowInkWell.focusNode!.requestFocus();
    await tester.pump();
    expect(highlighted, isTrue);

    trailingFocus.requestFocus();
    await tester.pump();
    expect(highlighted, isFalse);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given trailing focus When it is focused Then the row reports it only when opted in', (tester) async {
    final trailingFocus = FocusNode(debugLabel: 'trailing');
    addTearDown(trailingFocus.dispose);
    var highlighted = false;

    await pumpUi(
      tester,
      SizedBox(
        width: 320,
        child: AppMediaRow(
          leading: const AppAvatar(placeholder: 'A', size: 32),
          title: const Text('Unassigned'),
          trailing: IconButton(focusNode: trailingFocus, onPressed: () {}, icon: const Icon(Icons.add)),
          highlightOnTrailingFocus: true,
          onHighlightChanged: (value) => highlighted = value,
        ),
      ),
    );

    trailingFocus.requestFocus();
    await tester.pump();
    expect(highlighted, isTrue);

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    expect(highlighted, isFalse);

    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given an open menu When a menu item is hovered Then the row stays unhighlighted', (tester) async {
    final controller = MenuController();
    addTearDown(controller.close);
    var highlighted = false;

    await pumpUi(
      tester,
      SizedBox(
        width: 320,
        child: AppMediaRow(
          leading: const AppAvatar(placeholder: 'A', size: 32),
          title: const Text('Alice'),
          trailing: AppMenuButton(
            controller: controller,
            tooltip: 'Face actions',
            items: [AppMenuItem(label: 'Reassign face…', icon: Icons.swap_horiz, onSelected: _noop)],
          ),
          onTap: _noop,
          highlightOnTrailingFocus: true,
          onHighlightChanged: (value) => highlighted = value,
        ),
      ),
    );

    await tester.tap(find.byTooltip('Face actions'));
    await tester.pumpAndSettle();
    expect(controller.isOpen, isTrue);

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await gesture.moveTo(tester.getCenter(find.text('Reassign face…')));
    await tester.pumpAndSettle();

    expect(highlighted, isFalse);

    controller.close();
    await tester.pumpAndSettle();
    expect(highlighted, isFalse);

    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given media rows under the dark theme When rendered Then the state scene is captured', (tester) async {
    final trailingFocus = FocusNode(debugLabel: 'golden-trailing');
    addTearDown(trailingFocus.dispose);

    await _pumpGolden(
      tester,
      theme: AppTheme.dark,
      child: _stateScene(trailingFocus: trailingFocus),
    );

    final rowInkWell = tester.widget<InkWell>(
      find.descendant(of: find.byKey(const ValueKey('media-row-focus')), matching: find.byType(InkWell)).first,
    );
    rowInkWell.focusNode!.requestFocus();
    await tester.pumpAndSettle();

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byKey(const ValueKey('media-row-hover'))));
    await tester.pumpAndSettle();

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_media_row_states_dark.png'));
  });

  testWidgets('Given media rows under the light theme When rendered Then the state scene is captured', (tester) async {
    final trailingFocus = FocusNode(debugLabel: 'golden-trailing');
    addTearDown(trailingFocus.dispose);

    await _pumpGolden(
      tester,
      theme: AppTheme.light,
      child: _stateScene(trailingFocus: trailingFocus),
    );

    trailingFocus.requestFocus();
    await tester.pumpAndSettle();

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byKey(const ValueKey('media-row-hover'))));
    await tester.pumpAndSettle();

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_media_row_states_light.png'));
  });

  testWidgets('Given a highlighted row When rendered Then the highlighted scene is captured', (tester) async {
    await _pumpGolden(tester, theme: AppTheme.dark, child: _highlightedScene(), viewport: const Size(420, 170));

    await expectLater(find.byKey(_goldenKey), matchesGoldenFile('goldens/app_media_row_highlighted_dark.png'));
  });
}

void _noop() {}

const _goldenKey = ValueKey('app-media-row-golden');
const _goldenViewport = Size(460, 300);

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

Widget _stateScene({required FocusNode trailingFocus}) {
  return SizedBox(
    width: 380,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _row(title: 'Rest'),
        _row(key: const ValueKey('media-row-hover'), title: 'Hover'),
        _row(key: const ValueKey('media-row-focus'), title: 'Focus'),
        _row(title: 'Highlighted', highlighted: true),
        _row(title: 'Trailing focus', trailingFocus: trailingFocus),
      ],
    ),
  );
}

Widget _highlightedScene() {
  return const SizedBox(
    width: 380,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _MediaRowRow(title: 'Alice', highlighted: true),
        _MediaRowRow(title: 'Bob'),
      ],
    ),
  );
}

Widget _row({Key? key, required String title, bool highlighted = false, FocusNode? trailingFocus}) {
  return _MediaRowRow(key: key, title: title, highlighted: highlighted, trailingFocus: trailingFocus);
}

class _MediaRowRow extends StatelessWidget {
  const _MediaRowRow({super.key, required this.title, this.highlighted = false, this.trailingFocus});

  final String title;
  final bool highlighted;
  final FocusNode? trailingFocus;

  @override
  Widget build(BuildContext context) {
    return AppMediaRow(
      leading: AppAvatar(placeholder: title, size: 32),
      title: Text(title),
      trailing: trailingFocus == null
          ? const AppBadge(label: '3')
          : IconButton(focusNode: trailingFocus, onPressed: _noop, icon: const Icon(AppIcons.moreHoriz)),
      highlighted: highlighted,
      highlightOnTrailingFocus: trailingFocus != null,
      onTap: _noop,
    );
  }
}
