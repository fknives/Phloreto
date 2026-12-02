import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/domain/domain.dart';

void main() {
  group('delegate', () {
    const sut = LanguageDelegate();

    test('Given supported locales When checked Then English and Hungarian are accepted', () {
      expect(sut.isSupported(const Locale('en')), isTrue);
      expect(sut.isSupported(const Locale('hu')), isTrue);
      expect(sut.isSupported(const Locale('de')), isFalse);
    });

    test('Given a supported locale When loaded Then the matching language is returned', () async {
      expect(await sut.load(const Locale('en')), isA<En>());
      expect(await sut.load(const Locale('hu')), isA<Hu>());
    });

    test('Given an existing delegate When asked to reload Then it does not', () {
      expect(sut.shouldReload(const LanguageDelegate()), isFalse);
    });
  });

  group('failure messages', () {
    test('Given every failure reason When localized Then a message is available in both languages', () {
      for (final reason in AppFailureReason.values) {
        final failure = FolderFailure(reason);

        expect(failure.message(const En()), isNotEmpty, reason: 'English missing ${reason.name}');
        expect(failure.message(const Hu()), isNotEmpty, reason: 'Hungarian missing ${reason.name}');
      }
    });

    test('Given the failure extension When localized Then it delegates to the failure message', () {
      const failure = FolderFailure(AppFailureReason.readStats);

      expect(failure.message(const En()), const En().failureMessage(AppFailureReason.readStats));
      expect(failure.message(const Hu()), const Hu().failureMessage(AppFailureReason.readStats));
    });
  });

  group('count formatting', () {
    test('Given a large count When localized Then each language uses its separator', () {
      expect(const En().imageCount(1234), '1,234 images');
      expect(const Hu().imageCount(1234), '1 234 kép');
    });
  });
}
