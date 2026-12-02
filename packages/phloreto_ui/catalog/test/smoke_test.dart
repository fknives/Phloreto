import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui_catalog/catalog.dart';
import 'package:phloreto_ui_catalog/directories.dart';

void main() {
  test('catalog has the design-system sections', () {
    final directories = buildDirectories();
    final names = directories.map((node) => node.name).toList();
    expect(names, containsAll(['Foundations', 'Components']));
    expect(names, isNot(contains('Screens')));

    final components = directories.firstWhere((node) => node.name == 'Components');
    expect(components.children?.map((node) => node.name), contains('Spinner'));
  });

  testWidgets('catalog boots', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1600, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const PhloretoUiCatalog());
    await tester.pump(const Duration(seconds: 1));

    expect(find.textContaining('Welcome to Widgetbook'), findsOneWidget);
  });
}
