import 'package:test/test.dart';

import '../helpers.dart';

void main() {
  configureSqliteForTests();

  group('insert-time grouping', () {
    test('Given an existing person When a similar face is saved Then it joins that person', () async {
      final database = await openTestStorage(recognition: testRecognition(minFaces: 1));
      addTearDown(database.close);

      await database.saveImageResult(
        relativePath: 'a.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [
          vectorFace([1, 0, 0, 0]),
        ],
      );
      final first = (await database.watchFacesForImage('a.jpg').first).single;
      expect(first.id, isNotNull);

      await database.saveImageResult(
        relativePath: 'b.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [
          vectorFace([0.8, 0.6, 0, 0]),
        ],
      );
      final second = (await database.watchFacesForImage('b.jpg').first).single;

      expect(second.personId, first.personId);
      expect(await database.watchPersons().first, hasLength(1));
    });

    test('Given an existing person When an identical embedding is saved Then it reuses that person', () async {
      final database = await openTestStorage(recognition: testRecognition(minFaces: 1));
      addTearDown(database.close);

      await database.saveImageResult(
        relativePath: 'a.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [
          vectorFace([1, 0, 0, 0]),
        ],
      );
      final first = (await database.watchFacesForImage('a.jpg').first).single;

      await database.saveImageResult(
        relativePath: 'b.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [
          vectorFace([1, 0, 0, 0]),
        ],
      );
      final second = (await database.watchFacesForImage('b.jpg').first).single;

      expect(second.personId, first.personId);
      expect(await database.watchPersons().first, hasLength(1));
    });

    test('Given minFaces When fewer faces arrive Then people are deferred', () async {
      final database = await openTestStorage();
      addTearDown(database.close);

      await database.saveImageResult(
        relativePath: 'a.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [
          vectorFace([1, 0, 0, 0]),
        ],
      );
      await database.saveImageResult(
        relativePath: 'b.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [
          vectorFace([0.96, 0.28, 0, 0]),
        ],
      );

      expect((await database.watchFacesForImage('a.jpg').first).single.personId, isNull);
      expect((await database.watchFacesForImage('b.jpg').first).single.personId, isNull);
      expect(await database.watchPersons().first, isEmpty);

      await database.saveImageResult(
        relativePath: 'c.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [
          vectorFace([0.8, 0.6, 0, 0]),
        ],
      );

      final personIds = {
        (await database.watchFacesForImage('a.jpg').first).single.personId,
        (await database.watchFacesForImage('b.jpg').first).single.personId,
        (await database.watchFacesForImage('c.jpg').first).single.personId,
      };
      expect(personIds, hasLength(1));
      expect(personIds.single, isNotNull);
      expect(await database.watchPersons().first, hasLength(1));
    });

    test('Given an auto person When the same face is rescanned Then it stays on that person', () async {
      final database = await openTestStorage(recognition: testRecognition(minFaces: 1));
      addTearDown(database.close);

      await database.saveImageResult(
        relativePath: 'a.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [
          vectorFace([1, 0, 0, 0]),
        ],
      );
      final personId = (await database.watchFacesForImage('a.jpg').first).single.personId;
      expect(personId, isNotNull);

      await database.saveImageResult(
        relativePath: 'a.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [
          vectorFace([1, 0, 0, 0]),
        ],
      );
      final rescan = (await database.watchFacesForImage('a.jpg').first).single;

      expect(rescan.personId, personId);
      expect(await database.watchPersons().first, hasLength(1));
    });

    test('Given a failing insert When grouping has run Then the image, faces and people are rolled back', () async {
      final database = await openTestStorage(recognition: testRecognition(minFaces: 1));
      addTearDown(database.close);

      await database.saveImageResult(
        relativePath: 'a.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [
          vectorFace([1, 0, 0, 0]),
        ],
      );
      expect(await database.watchPersons().first, hasLength(1));

      await expectLater(
        database.saveImageResult(
          relativePath: 'b.jpg',
          width: 100,
          height: 100,
          sizeBytes: 100,
          mtimeMs: 1000,
          detectedFaces: [
            // This face would create a new person during grouping.
            vectorFace([0, 1, 0, 0]),
            // Invalid score: the face CHECK fails after grouping ran.
            vectorFace([0, 0, 1, 0], score: 1.5),
          ],
        ),
        throwsA(anything),
      );

      expect(await database.imageByRelativePath('b.jpg'), isNull);
      expect(await database.watchPersons().first, hasLength(1));
      expect(await database.watchFacesForImage('a.jpg').first, hasLength(1));
    });
  });
}
