import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

void main() {
  test('Given the icon vocabulary Then every entry is unique', () {
    expect(AppIcons.all, isNotEmpty);
    expect({for (final entry in AppIcons.all) entry.$1}, hasLength(AppIcons.all.length));
    expect({for (final entry in AppIcons.all) entry.$2}, hasLength(AppIcons.all.length));
  });

  test('Given the design-system sources When icons are used Then they come from AppIcons', () {
    final files = Directory('lib/src')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart') && !file.path.endsWith('app_icons.dart'));

    final offenders = [
      for (final file in files)
        if (file.readAsStringSync().contains('Symbols.')) file.path,
    ];

    expect(offenders, isEmpty, reason: 'Use AppIcons instead of importing Material Symbols directly.');
  });
}
