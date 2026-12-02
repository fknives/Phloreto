import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/features/person/widgets/person_name_input.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

class _Host extends StatefulWidget {
  const _Host({required this.controller, required this.onRename, required this.onEditingEnded, this.name = 'Alice'});

  final PersonNameInputController controller;
  final ValueChanged<String?> onRename;
  final VoidCallback onEditingEnded;
  final String? name;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late String? _name = widget.name;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: Center(
          child: PersonNameInput(
            name: _name,
            controller: widget.controller,
            onRename: (name) {
              widget.onRename(name);
              setState(() => _name = name);
            },
            onEditingEnded: widget.onEditingEnded,
          ),
        ),
      ),
    );
  }
}

Future<void> _pump(
  WidgetTester tester, {
  required PersonNameInputController controller,
  required ValueChanged<String?> onRename,
  required VoidCallback onEditingEnded,
  String? name = 'Alice',
}) async {
  await tester.pumpWidget(
    _Host(controller: controller, onRename: onRename, onEditingEnded: onEditingEnded, name: name),
  );
  await tester.pumpAndSettle();
}

String _fieldText(WidgetTester tester) {
  return tester.widget<TextField>(find.byType(TextField)).controller!.text;
}

void main() {
  testWidgets('keeps its fixed width as the name grows', (tester) async {
    final controller = PersonNameInputController();
    final names = <String?>[];
    await _pump(tester, controller: controller, onRename: names.add, onEditingEnded: () {});

    final width = tester.getSize(find.byType(TextField)).width;
    await tester.enterText(find.byType(TextField), 'Hannah');
    await tester.pump();

    expect(tester.getSize(find.byType(TextField)).width, width);
  });

  testWidgets('Enter saves the draft', (tester) async {
    final controller = PersonNameInputController();
    final names = <String?>[];
    var ended = 0;
    await _pump(tester, controller: controller, onRename: names.add, onEditingEnded: () => ended++);

    await tester.enterText(find.byType(TextField), 'Hannah');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(names, ['Hannah']);
    expect(ended, 1);
  });

  testWidgets('clearing commits a null name', (tester) async {
    final controller = PersonNameInputController();
    final names = <String?>[];
    await _pump(tester, controller: controller, onRename: names.add, onEditingEnded: () {});

    await tester.enterText(find.byType(TextField), '');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(names, [null]);
    expect(_fieldText(tester), isEmpty);
  });

  testWidgets('Escape reverts the draft', (tester) async {
    final controller = PersonNameInputController();
    final names = <String?>[];
    await _pump(tester, controller: controller, onRename: names.add, onEditingEnded: () {});

    await tester.enterText(find.byType(TextField), 'Hannah');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(names, isEmpty);
    expect(_fieldText(tester), 'Alice');
  });

  testWidgets('the controller commits before another action', (tester) async {
    final controller = PersonNameInputController();
    final names = <String?>[];
    var ended = 0;
    await _pump(tester, controller: controller, onRename: names.add, onEditingEnded: () => ended++);

    await tester.enterText(find.byType(TextField), 'Hannah');
    controller.commit();
    await tester.pumpAndSettle();

    expect(names, ['Hannah']);
    expect(ended, 1);
  });
}
