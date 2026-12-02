import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/app/theme_mode_cubit.dart';

void main() {
  late ThemeModeCubit sut;

  setUp(() {
    sut = ThemeModeCubit();
  });

  tearDown(() async {
    await sut.close();
  });

  group('cycle', () {
    test('Given the system theme When cycled Then it becomes dark', () {
      sut.cycle();

      expect(sut.state, ThemeMode.dark);
    });

    test('Given the dark theme When cycled Then it becomes light', () {
      sut.set(ThemeMode.dark);
      sut.cycle();

      expect(sut.state, ThemeMode.light);
    });

    test('Given the light theme When cycled Then it becomes system', () {
      sut.set(ThemeMode.light);
      sut.cycle();

      expect(sut.state, ThemeMode.system);
    });
  });

  group('set', () {
    test('Given a mode When set Then that mode is emitted', () {
      sut.set(ThemeMode.light);

      expect(sut.state, ThemeMode.light);
    });
  });
}
