import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/domain/domain.dart';

import '../../support/library_fakes.dart';
import '../../support/photos_fixtures.dart';
import '../../support/people_fakes.dart';

void main() {
  late FakeLibraryRepository library;
  late FakePeopleRepository people;
  late GetImageDetails sut;

  setUp(() {
    library = FakeLibraryRepository(snapshot: photosSnapshot);
    people = FakePeopleRepository();
    sut = GetImageDetails(library, people);

    addTearDown(library.dispose);
    addTearDown(people.dispose);
  });

  group('library scope', () {
    test('Given a library snapshot When an image is requested Then its neighbours are returned', () async {
      final result = await sut('Fatal_Error_2020.jpg', scope: const LibraryScope());

      expect(
        result.valueOrNull,
        ImageDetails(
          image: photosSnapshot.imageByPath('Fatal_Error_2020.jpg')!,
          previousPath: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
          nextPath: 'Fatal_Error_es_Beck_Zoli.jpg',
        ),
      );
    });

    test('Given a missing image When it is requested Then null is returned', () async {
      final result = await sut('missing.jpg', scope: const LibraryScope());

      expect(result.valueOrNull, isNull);
    });

    test('Given no open library When an image is requested Then a no-library failure is returned', () async {
      library.emit(null);

      final result = await sut('Fatal_Error_2020.jpg', scope: const LibraryScope());

      expect(result.failureOrNull, isA<ImageFailure>());
      expect((result.failureOrNull! as ImageFailure).reason, AppFailureReason.noLibraryOpen);
    });
  });

  group('person scope', () {
    test('Given a person with one image When it is requested Then only that image is used', () async {
      people.personImages = [photosSnapshot.images[3]];

      final result = await sut('Rimocz_Zsola_Fatal_Error.jpg', scope: const PersonScope(1));

      expect(
        result.valueOrNull,
        ImageDetails(
          image: photosSnapshot.imageByPath('Rimocz_Zsola_Fatal_Error.jpg')!,
          previousPath: null,
          nextPath: null,
        ),
      );

      final outside = await sut('Fatal_Error_2020.jpg', scope: const PersonScope(1));
      expect(outside.valueOrNull, isNull);
    });

    test('Given person images When name order is requested Then neighbours follow that order', () async {
      people.personImages = [
        photosSnapshot.imageByPath('A_Dal_2019_Fatal_Error_2019-02-16.jpg')!,
        photosSnapshot.imageByPath('Rimocz_Zsola_Fatal_Error.jpg')!,
        photosSnapshot.imageByPath('Fatal_Error_es_Beck_Zoli.jpg')!,
      ];

      final result = await sut('Rimocz_Zsola_Fatal_Error.jpg', scope: const PersonScope(1));

      expect(
        result.valueOrNull,
        ImageDetails(
          image: photosSnapshot.imageByPath('Rimocz_Zsola_Fatal_Error.jpg')!,
          previousPath: 'Fatal_Error_es_Beck_Zoli.jpg',
          nextPath: null,
        ),
      );
    });

    test('Given person images When newest order is requested Then neighbours follow that order', () async {
      people.personImages = [
        photosSnapshot.imageByPath('A_Dal_2019_Fatal_Error_2019-02-16.jpg')!,
        photosSnapshot.imageByPath('Rimocz_Zsola_Fatal_Error.jpg')!,
        photosSnapshot.imageByPath('Fatal_Error_es_Beck_Zoli.jpg')!,
      ];

      final result = await sut('Rimocz_Zsola_Fatal_Error.jpg', scope: const PersonScope(1, order: ImageOrder.newest));

      expect(
        result.valueOrNull,
        ImageDetails(
          image: photosSnapshot.imageByPath('Rimocz_Zsola_Fatal_Error.jpg')!,
          previousPath: 'Fatal_Error_es_Beck_Zoli.jpg',
          nextPath: null,
        ),
      );
    });

    test('Given a person image read failure When it is requested Then the failure is returned', () async {
      const failure = ImageFailure(AppFailureReason.readPersonImages);
      people.imagesResult = const Err(failure);

      final result = await sut('Rimocz_Zsola_Fatal_Error.jpg', scope: const PersonScope(1));

      expect(result.failureOrNull, same(failure));
    });
  });
}
