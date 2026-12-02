import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/data/repositories/preferences_repository_impl.dart';
import 'package:phloreto/domain/domain.dart';

void main() {
  late PreferencesRepository sut;

  setUp(() {
    sut = PreferencesRepositoryImpl();
  });

  test('Given a new preferences repository When read Then details are closed', () {
    expect(sut.imageDetailsOpen, isFalse);
  });

  test('Given details opened When the preference is written Then it is kept in memory', () {
    sut.imageDetailsOpen = true;

    expect(sut.imageDetailsOpen, isTrue);
  });
}
