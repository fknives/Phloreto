import 'package:phloreto_storage/phloreto_storage.dart';
import 'package:test/test.dart';

import '../helpers.dart';

void main() {
  configureSqliteForTests();

  group('people watches', () {
    test('Given a face watch When the person is renamed Then the watch emits the new name', () async {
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
      final personId = (await database.watchFacesForImage('a.jpg').first).single.personId!;

      final renamed = database
          .watchFacesForImage('a.jpg')
          .firstWhere((faces) => faces.isNotEmpty && faces.single.person?.name == 'Alice');

      await database.renamePerson(personId, 'Alice');

      final faces = await renamed.timeout(const Duration(seconds: 5));
      expect(faces.single.person!.name, 'Alice');
      expect(faces.single.person!.id, personId);
    });

    test('Given a person watch When they change Then only that person emits updates', () async {
      final database = await openTestStorage(recognition: testRecognition(minFaces: 1));
      addTearDown(database.close);

      await database.saveImageResult(
        relativePath: 'a.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [newFace(), newFace(axis: 1, x1: 20, x2: 30)],
      );
      final faces = await database.watchFacesForImage('a.jpg').first;
      final alice = faces[0].personId!;
      final bob = faces[1].personId!;
      await database.renamePerson(alice, 'Alice');
      await database.renamePerson(bob, 'Bob');

      final initial = await database.watchPerson(alice).first;
      expect(initial?.id, alice);
      expect(initial?.name, 'Alice');

      final renamed = database.watchPerson(alice).firstWhere((person) => person?.name == 'Alexandra');
      await database.renamePerson(alice, 'Alexandra');
      expect((await renamed.timeout(const Duration(seconds: 5)))?.id, alice);

      final bobRenamed = database.watchPerson(bob).firstWhere((person) => person?.name == 'Robert');
      await database.renamePerson(bob, 'Robert');
      expect((await bobRenamed.timeout(const Duration(seconds: 5)))?.id, bob);

      final removed = database.watchPerson(alice).firstWhere((person) => person == null);
      await database.mergePersons(sourcePersonIds: [alice], targetPersonId: bob);
      expect(await removed.timeout(const Duration(seconds: 5)), isNull);
    });

    test('Given a person image watch When their faces change Then only that gallery emits', () async {
      final database = await openTestStorage(recognition: testRecognition(minFaces: 1));
      addTearDown(database.close);

      await database.saveImageResult(
        relativePath: 'a.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [newFace(), newFace(axis: 1, x1: 20, x2: 30)],
      );
      final faces = await database.watchFacesForImage('a.jpg').first;
      final alice = faces[0].personId!;
      final bob = faces[1].personId!;

      expect((await database.watchImagesForPerson(alice).first).map((image) => image.relativePath), ['a.jpg']);
      expect((await database.watchImagesForPerson(bob).first).map((image) => image.relativePath), ['a.jpg']);

      await database.saveImageResult(
        relativePath: 'b.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 2000,
        detectedFaces: [newFace(axis: 2)],
      );
      final bFace = (await database.watchFacesForImage('b.jpg').first).single;
      final updated = database.watchImagesForPerson(alice).firstWhere((images) => images.length == 2);

      await database.assignFaceToPerson(bFace.id, alice);

      final images = await updated.timeout(const Duration(seconds: 5));
      expect(images.map((image) => image.relativePath), containsAll(['a.jpg', 'b.jpg']));
      expect((await database.watchImagesForPerson(bob).first).map((image) => image.relativePath), ['a.jpg']);
    });

    test('Given stored images When watched Then they apply name, newest and oldest order', () async {
      final database = await openTestStorage(recognition: testRecognition(minFaces: 2));
      addTearDown(database.close);

      Future<int> save(String path, int mtimeMs) async {
        await database.saveImageResult(
          relativePath: path,
          width: 100,
          height: 100,
          sizeBytes: 100,
          mtimeMs: mtimeMs,
          detectedFaces: [newFace()],
        );
        return (await database.watchFacesForImage(path).first).single.id;
      }

      final aliceFace = await save('a.jpg', 1000);
      final alice = await database.createPersonForFace(aliceFace, name: 'Alice');
      for (final (path, mtimeMs) in [('b.jpg', 3000), ('c.jpg', 2000)]) {
        final faceId = await save(path, mtimeMs);
        await database.assignFaceToPerson(faceId, alice.id);
      }

      Future<List<String>> paths(ImageSortOrder order) async => [
        for (final image in await database.watchImagesForPerson(alice.id, order: order).first) image.relativePath,
      ];

      expect(await paths(ImageSortOrder.name), ['a.jpg', 'b.jpg', 'c.jpg']);
      expect(await paths(ImageSortOrder.newest), ['b.jpg', 'c.jpg', 'a.jpg']);
      expect(await paths(ImageSortOrder.oldest), ['a.jpg', 'c.jpg', 'b.jpg']);
      expect(
        (await database.watchImagesForPerson(alice.id, order: ImageSortOrder.newest).first).map(
          (image) => image.relativePath,
        ),
        ['b.jpg', 'c.jpg', 'a.jpg'],
      );
    });

    test('Given mixed faces When the watch emits Then named, unnamed and unassigned faces are ordered', () async {
      final database = await openTestStorage(recognition: testRecognition(minFaces: 2));
      addTearDown(database.close);

      await database.saveImageResult(
        relativePath: 'a.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [
          vectorFace([1, 0, 0, 0], x1: 0, x2: 10, score: 0.7),
          vectorFace([1, 0, 0, 0], x1: 20, x2: 30, score: 0.8),
          vectorFace([0, 1, 0, 0], x1: 40, x2: 50, score: 0.9),
          vectorFace([0, 0, 1, 0], x1: 60, x2: 70, score: 0.95),
        ],
      );

      final initial = await database.watchFacesForImage('a.jpg').first;
      final namedFace = initial.firstWhere((face) => face.score == 0.95);
      await database.createPersonForFace(namedFace.id, name: 'Named');

      final faces = await database.watchFacesForImage('a.jpg').first;
      expect([for (final face in faces) face.score], [0.95, 0.8, 0.7, 0.9]);
      expect(faces.first.person?.name, 'Named');
      expect(faces[1].person?.name, isNull);
      expect(faces.last.person, isNull);
    });
  });
}
