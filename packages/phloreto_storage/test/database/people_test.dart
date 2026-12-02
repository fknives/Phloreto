import 'package:phloreto_storage/phloreto_storage.dart';

import 'package:test/test.dart';

import '../helpers.dart';

void main() {
  configureSqliteForTests();

  group('people', () {
    test('Given an automatic person When renamed Then it is pinned', () async {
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
      final person = (await database.watchFacesForImage('a.jpg').first).single.personId!;
      expect((await database.personById(person))!.isPinned, isFalse);

      await database.renamePerson(person, 'Alice');

      final renamed = await database.personById(person);
      expect(renamed!.name, 'Alice');
      expect(renamed.isPinned, isTrue);

      await database.renamePerson(person, null);
      final cleared = await database.personById(person);
      expect(cleared!.name, isNull);
      expect(cleared.isPinned, isTrue);
    });

    test(
      'Given a person with several images When neighbours are requested Then only the target and adjacent images are returned',
      () async {
        final database = await openTestStorage(recognition: testRecognition(minFaces: 1));
        addTearDown(database.close);

        Future<StoredFace> save(String path, int mtimeMs) async {
          await database.saveImageResult(
            relativePath: path,
            width: 100,
            height: 100,
            sizeBytes: 100,
            mtimeMs: mtimeMs,
            detectedFaces: [newFace()],
          );
          return (await database.watchFacesForImage(path).first).single;
        }

        final a = await save('a.jpg', 1000);
        final personId = a.personId!;
        final b = await save('b.jpg', 2000);
        final c = await save('c.jpg', 3000);
        final d = await save('d.jpg', 4000);
        for (final face in [b, c, d]) {
          await database.assignFaceToPerson(face.id, personId);
        }

        expect((await database.imageNeighboursForPerson(personId, 'b.jpg')).map((image) => image.relativePath), [
          'a.jpg',
          'b.jpg',
          'c.jpg',
        ]);
        expect((await database.imageNeighboursForPerson(personId, 'a.jpg')).map((image) => image.relativePath), [
          'a.jpg',
          'b.jpg',
        ]);
        expect((await database.imageNeighboursForPerson(personId, 'd.jpg')).map((image) => image.relativePath), [
          'c.jpg',
          'd.jpg',
        ]);
        expect(await database.imageNeighboursForPerson(personId, 'missing.jpg'), isEmpty);
        expect(
          (await database.imageNeighboursForPerson(
            personId,
            'b.jpg',
            order: ImageSortOrder.newest,
          )).map((image) => image.relativePath),
          ['c.jpg', 'b.jpg', 'a.jpg'],
        );
      },
    );

    test('Given a person with one image When neighbours are requested Then only that image is returned', () async {
      final database = await openTestStorage(recognition: testRecognition(minFaces: 1));
      addTearDown(database.close);

      await database.saveImageResult(
        relativePath: 'only.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [newFace()],
      );
      final face = (await database.watchFacesForImage('only.jpg').first).single;
      final personId = face.personId!;

      final images = await database.imageNeighboursForPerson(personId, 'only.jpg');

      expect(images.map((image) => image.relativePath), ['only.jpg']);
    });

    test('Given two people When an avatar is set Then the face must belong to that person', () async {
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
      expect(faces, hasLength(2));
      final alice = faces[0].personId!;
      final bob = faces[1].personId!;
      expect(alice, isNot(bob));

      await database.renamePerson(alice, 'Alice');
      await database.renamePerson(bob, 'Bob');
      expect((await database.personById(alice))!.isPinned, isTrue);
      expect((await database.personById(bob))!.isPinned, isTrue);

      final aliceFace = faces.firstWhere((face) => face.personId == alice);
      final bobFace = faces.firstWhere((face) => face.personId == bob);

      await database.setPersonAvatar(alice, aliceFace.id);
      expect((await database.personById(alice))!.avatar?.faceId, aliceFace.id);

      final imageFaces = await database.watchFacesForImage('a.jpg').first;
      final aliceView = imageFaces.firstWhere((face) => face.personId == alice);
      expect(aliceView.person!.avatar!.faceId, aliceFace.id);
      expect(aliceView.person!.avatar!.imageRelativePath, 'a.jpg');
      expect(aliceView.person!.avatar!.box.x1, aliceFace.box.x1);

      await expectLater(database.setPersonAvatar(alice, bobFace.id), throwsA(isA<StorageException>()));
    });

    test(
      'Given mixed faces When watchFacesForImage runs Then named, unnamed and unassigned faces are ordered',
      () async {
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
      },
    );

    test('Given a face on another person When assigned Then it moves and pins the target', () async {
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
      expect(alice, isNot(bob));

      final movedFace = faces.firstWhere((face) => face.personId == alice);
      await database.setPersonAvatar(alice, movedFace.id);
      expect((await database.personById(alice))!.avatar?.faceId, movedFace.id);

      await database.assignFaceToPerson(movedFace.id, bob);

      final updated = await database.watchFacesForImage('a.jpg').first;
      expect(updated.firstWhere((face) => face.id == movedFace.id).personId, bob);
      expect((await database.personById(alice))!.avatar, isNull, reason: 'the moved face was her avatar');
      expect((await database.personById(bob))!.isPinned, isTrue);
      expect(await database.watchImagesForPerson(alice).first, isEmpty);

      await expectLater(database.assignFaceToPerson(9999, bob), throwsA(isA<StorageException>()));
      await expectLater(database.assignFaceToPerson(movedFace.id, 9999), throwsA(isA<StorageException>()));
    });

    test('Given an unassigned face When createPersonForFace runs Then it is named and pinned', () async {
      final database = await openTestStorage(recognition: testRecognition(minFaces: 2));
      addTearDown(database.close);

      await database.saveImageResult(
        relativePath: 'a.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [newFace()],
      );
      final face = (await database.watchFacesForImage('a.jpg').first).single;
      expect(face.personId, isNull, reason: 'minFaces=2 defers the person');

      final person = await database.createPersonForFace(face.id, name: 'Alice');

      expect(person.name, 'Alice');
      expect(person.isPinned, isTrue);
      expect(person.avatar?.faceId, face.id);
      expect((await database.watchFacesForImage('a.jpg').first).single.personId, person.id);
      expect(await database.watchImagesForPerson(person.id).first, hasLength(1));

      await expectLater(database.createPersonForFace(face.id, name: '   '), throwsArgumentError);
      await expectLater(database.createPersonForFace(9999, name: 'Bob'), throwsA(isA<StorageException>()));
    });

    test(
      'Given stored faces and people When resetFaceData runs Then they are removed but image dimensions remain',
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
        final person = (await database.watchFacesForImage('a.jpg').first).single.personId!;
        await database.renamePerson(person, 'Alice');

        await database.resetFaceData();

        expect(await database.watchFacesForImage('a.jpg').first, isEmpty);
        expect(await database.watchPersons().first, isEmpty);
        final stored = await database.imageByRelativePath('a.jpg');
        expect(stored!.width, 100);
        expect(stored.processedAt, isNull);
        final plan = await database.planScan([stampFor('a.jpg')]);
        expect(plan.pathsToScan, ['a.jpg']);
      },
    );
  });
}
