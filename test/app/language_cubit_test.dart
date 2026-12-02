import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/app/language_cubit.dart';

void main() {
  late LanguageCubit sut;

  setUp(() {
    sut = LanguageCubit();
  });

  tearDown(() async {
    await sut.close();
  });

  group('cycle', () {
    test('Given the system language When cycled Then English is selected', () {
      sut.cycle();

      expect(sut.state, const Locale('en'));
    });

    test('Given English When cycled Then Hungarian is selected', () {
      sut.set(const Locale('en'));
      sut.cycle();

      expect(sut.state, const Locale('hu'));
    });

    test('Given Hungarian When cycled Then the system language is selected', () {
      sut.set(const Locale('hu'));
      sut.cycle();

      expect(sut.state, isNull);
    });
  });

  group('set', () {
    test('Given a locale When set Then that locale is emitted', () {
      sut.set(const Locale('hu'));

      expect(sut.state, const Locale('hu'));
    });
  });
}
