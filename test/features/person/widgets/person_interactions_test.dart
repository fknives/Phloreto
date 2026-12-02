import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/features/person/widgets/person_interactions.dart';

void main() {
  testWidgets('autofocuses the page and closes on Escape', (tester) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    var closes = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: PersonInteractions(
          focusNode: focusNode,
          onClose: () => closes++,
          child: const Scaffold(body: Text('Person')),
        ),
      ),
    );
    await tester.pump();

    expect(focusNode.hasFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();

    expect(closes, 1);
  });

  testWidgets('does not require an onClose binding', (tester) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: PersonInteractions(
          focusNode: focusNode,
          child: const Scaffold(body: Text('Person')),
        ),
      ),
    );
    await tester.pump();

    expect(focusNode.hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
