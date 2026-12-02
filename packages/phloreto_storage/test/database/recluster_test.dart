import 'package:test/test.dart';

import '../helpers.dart';

void main() {
  configureSqliteForTests();

  group('recluster', () {
    test('Given stored embeddings When maxDistance changes Then existing groups are rebuilt', () async {
      final database = await openTestStorage(recognition: testRecognition(minFaces: 1, maxDistance: 0.1));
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
          vectorFace([0.8, 0.6, 0, 0]),
        ],
      );
      expect(await database.watchPersons().first, hasLength(2));

      await database.updateSettings(recognition: database.settings.recognition.copyWith(maxDistance: 0.5));
      await database.recluster();

      final people = await database.watchPersons().first;
      expect(people, hasLength(1));
      final aPerson = (await database.watchFacesForImage('a.jpg').first).single.personId;
      final bPerson = (await database.watchFacesForImage('b.jpg').first).single.personId;
      expect(aPerson, isNotNull);
      expect(bPerson, aPerson);
    });

    test('Given grouped faces When minFaces increases Then some faces become unassigned', () async {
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

      await database.updateSettings(recognition: database.settings.recognition.copyWith(minFaces: 3));
      await database.recluster();

      expect(await database.watchPersons().first, isEmpty);
      expect((await database.watchFacesForImage('a.jpg').first).single.personId, isNull);
    });

    test('Given a pinned person When reclustering Then it keeps members and absorbs matches', () async {
      final database = await openTestStorage(recognition: testRecognition(minFaces: 1, maxDistance: 0.1));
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
      final alice = (await database.watchFacesForImage('a.jpg').first).single.personId!;
      await database.renamePerson(alice, 'Alice');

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
      expect(await database.watchPersons().first, hasLength(2));

      await database.updateSettings(recognition: database.settings.recognition.copyWith(maxDistance: 0.5));
      await database.recluster();

      final people = await database.watchPersons().first;
      expect(people, hasLength(1));
      expect(people.single.id, alice);
      expect(people.single.name, 'Alice');
      expect(people.single.isPinned, isTrue);
      expect(people.single.avatar, isNotNull);
      expect((await database.watchFacesForImage('a.jpg').first).single.personId, alice);
      expect((await database.watchFacesForImage('b.jpg').first).single.personId, alice);
    });
  });
}
