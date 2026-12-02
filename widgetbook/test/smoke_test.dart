import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_widgetbook/directories.dart';
import 'package:phloreto_widgetbook/widgetbook.dart';

void main() {
  test('catalog has the screen stories', () {
    final directories = buildDirectories();
    final names = directories.map((node) => node.name).toList();
    expect(names, ['Screens']);

    final screens = directories.single;
    expect(screens.children, isNotEmpty);
  });

  testWidgets('catalog boots', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1600, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const PhloretoWidgetbook());
    await tester.pump(const Duration(seconds: 1));

    expect(find.textContaining('Welcome to Widgetbook'), findsOneWidget);
  });
}
