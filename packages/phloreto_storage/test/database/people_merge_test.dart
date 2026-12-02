import 'package:phloreto_storage/phloreto_storage.dart';

import 'package:test/test.dart';

import '../helpers.dart';

void main() {
  configureSqliteForTests();

  group('people merge', () {
    test(
      'Given a named source person When merged Then every face moves and missing name and avatar are inherited',
      () async {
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
        final target = faces[0].personId!;
        final source = faces[1].personId!;
        await database.renamePerson(source, 'Source');

        final sourceFace = faces.firstWhere((face) => face.personId == source);
        await database.setPersonAvatar(source, sourceFace.id);
        await database.setPersonAvatar(target, null);

        await database.mergePersons(sourcePersonIds: [source], targetPersonId: target);

        final merged = await database.personById(target);
        expect(await database.personById(source), isNull);
        expect(merged!.name, 'Source');
        expect(merged.isPinned, isTrue);
        expect(merged.avatar?.faceId, sourceFace.id);
        final images = await database.watchImagesForPerson(target).first;
        expect(images, hasLength(1));
        expect((await database.imageByRelativePath('a.jpg'))!.faceCount, 2);
      },
    );

    test('Given several source people When merged Then they combine in chain order', () async {
      final database = await openTestStorage(recognition: testRecognition(minFaces: 1));
      addTearDown(database.close);

      await database.saveImageResult(
        relativePath: 'a.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [newFace(), newFace(axis: 1, x1: 20, x2: 30), newFace(axis: 2, x1: 40, x2: 50)],
      );
      final faces = await database.watchFacesForImage('a.jpg').first;
      final target = faces[0].personId!;
      final bob = faces[1].personId!;
      final carol = faces[2].personId!;

      await database.setPersonAvatar(target, null);
      await database.setPersonAvatar(bob, null);
      await database.renamePerson(bob, 'Bob');
      await database.renamePerson(carol, 'Carol');
      final carolFace = faces.firstWhere((face) => face.personId == carol);
      await database.setPersonAvatar(carol, carolFace.id);

      // Duplicates and the target itself are ignored; order still follows the list.
      await database.mergePersons(sourcePersonIds: [bob, bob, target, carol], targetPersonId: target);

      final merged = await database.personById(target);
      expect(await database.personById(bob), isNull);
      expect(await database.personById(carol), isNull);
      expect(merged!.name, 'Bob');
      expect(merged.avatar?.faceId, carolFace.id);
      expect(merged.isPinned, isTrue);

      final mergedFaces = await database.watchFacesForImage('a.jpg').first;
      expect(mergedFaces, hasLength(3));
      expect(mergedFaces.every((face) => face.personId == target), isTrue);
      expect(await database.watchImagesForPerson(target).first, hasLength(1));
      expect((await database.imageByRelativePath('a.jpg'))!.faceCount, 3);
    });

    test('Given a target with name and avatar When merged Then the target keeps them', () async {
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
      final target = faces[0].personId!;
      final source = faces[1].personId!;
      final targetFace = faces.firstWhere((face) => face.personId == target);
      final sourceFace = faces.firstWhere((face) => face.personId == source);

      await database.renamePerson(target, 'Alice');
      await database.setPersonAvatar(target, targetFace.id);
      await database.renamePerson(source, 'Bob');
      await database.setPersonAvatar(source, sourceFace.id);

      await database.mergePersons(sourcePersonIds: [source], targetPersonId: target);

      final merged = await database.personById(target);
      expect(merged!.name, 'Alice');
      expect(merged.avatar?.faceId, targetFace.id);
    });

    test('Given an invalid source id When merged Then every id is validated before changes', () async {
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
      final target = faces[0].personId!;
      final source = faces[1].personId!;
      await database.renamePerson(source, 'Source');

      await expectLater(
        database.mergePersons(sourcePersonIds: [source, 9999], targetPersonId: target),
        throwsA(isA<StorageException>()),
      );
      expect(await database.personById(source), isNotNull);
      expect((await database.personById(target))!.name, isNull);
      expect((await database.watchFacesForImage('a.jpg').first).map((face) => face.personId).toSet(), {target, source});

      await expectLater(
        database.mergePersons(sourcePersonIds: [source], targetPersonId: 9999),
        throwsA(isA<StorageException>()),
      );
      expect(await database.personById(source), isNotNull);
    });

    test('Given no source people When merged Then nothing changes', () async {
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

      await database.mergePersons(sourcePersonIds: const [], targetPersonId: person);

      final unchanged = await database.personById(person);
      expect(unchanged, isNotNull);
      expect(unchanged!.isPinned, isFalse);
    });
  });
}
