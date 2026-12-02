import 'package:test/test.dart';

import '../helpers.dart';

void main() {
  configureSqliteForTests();

  group('image resync', () {
    test(
      'Given a stored face When a matching detection is saved Then the row and its person and avatar are kept',
      () async {
        final database = await openTestStorage(recognition: testRecognition(minFaces: 1));
        addTearDown(database.close);

        await database.saveImageResult(
          relativePath: 'a.jpg',
          width: 100,
          height: 100,
          sizeBytes: 100,
          mtimeMs: 1000,
          detectedFaces: [newFace()],
        );
        final oldFace = (await database.watchFacesForImage('a.jpg').first).single;
        final personId = oldFace.personId!;
        expect((await database.personById(personId))!.avatar?.faceId, oldFace.id);

        await database.saveImageResult(
          relativePath: 'a.jpg',
          width: 100,
          height: 100,
          sizeBytes: 100,
          mtimeMs: 1000,
          detectedFaces: [newFace(x1: 2, y1: 2, x2: 12, y2: 12)],
        );
        final newFaceRow = (await database.watchFacesForImage('a.jpg').first).single;

        expect(newFaceRow.id, oldFace.id);
        expect(newFaceRow.personId, personId);
        expect((await database.personById(personId))!.avatar?.faceId, oldFace.id);
        expect((await database.watchFacesForImage('a.jpg').first).single.person!.avatar?.faceId, oldFace.id);
      },
    );

    test('Given stored faces When a rescan saves them in a different order Then they match by embedding', () async {
      final database = await openTestStorage(recognition: testRecognition(minFaces: 1));
      addTearDown(database.close);

      await database.saveImageResult(
        relativePath: 'a.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [newFace()],
      );
      final oldFace = (await database.watchFacesForImage('a.jpg').first).single;

      // Same embedding in a completely different place: still the same face.
      await database.saveImageResult(
        relativePath: 'a.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 2000,
        detectedFaces: [newFace(x1: 90, y1: 90, x2: 100, y2: 100)],
      );
      final rescanned = (await database.watchFacesForImage('a.jpg').first).single;

      expect(rescanned.id, oldFace.id);
      expect(rescanned.personId, oldFace.personId);
      expect(rescanned.box.x1, 90);
      expect(rescanned.box.y1, 90);
    });

    test('Given a stored face When its embedding changes Then the row is replaced', () async {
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
      final oldFace = (await database.watchFacesForImage('a.jpg').first).single;
      final oldPersonId = oldFace.personId!;
      expect((await database.personById(oldPersonId))!.avatar?.faceId, oldFace.id);

      await database.saveImageResult(
        relativePath: 'a.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 2000,
        detectedFaces: [
          vectorFace([0, 1, 0, 0]),
        ],
      );
      final rescanned = (await database.watchFacesForImage('a.jpg').first).single;

      expect(rescanned.id, isNot(oldFace.id));
      expect(rescanned.personId, isNot(oldPersonId));
      expect(await database.faceRowsForImageId(oldFace.imageId), hasLength(1));
      expect((await database.personById(oldPersonId))!.avatar, isNull);
    });

    test('Given people without avatars When an image is saved Then avatars are filled', () async {
      final database = await openTestStorage(recognition: testRecognition(minFaces: 1));
      addTearDown(database.close);

      await database.saveImageResult(
        relativePath: 'a.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [newFace()],
      );
      final person = (await database.watchFacesForImage('a.jpg').first).single;
      final personId = person.personId!;
      final faceId = person.id;
      expect((await database.personById(personId))!.avatar?.faceId, faceId);

      await database.setPersonAvatar(personId, null);
      expect((await database.personById(personId))!.avatar, isNull);

      await database.saveImageResult(
        relativePath: 'b.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [newFace(axis: 1, x1: 20, x2: 30)],
      );

      expect((await database.personById(personId))!.avatar?.faceId, faceId);
    });
  });
}
