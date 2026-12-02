import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:phloreto_storage/phloreto_storage.dart';
import 'package:test/test.dart';

import '../helpers.dart';

void main() {
  configureSqliteForTests();

  test('Given an open storage When settings change Then the settings cache stays in sync', () async {
    final folder = Directory.systemTemp.createTempSync('phloreto_storage_isolate_settings_');
    addTearDown(() => folder.deleteSync(recursive: true));

    final storage = await Storage.open(folderPath: folder.path, pipeline: testPipeline, recognition: testRecognition());
    addTearDown(storage.close);

    expect(storage.settings.pipeline, testPipeline);

    final change = await storage.updateSettings(recognition: testRecognition(minFaces: 1));
    expect(change.clusterChanged, isTrue);
    expect(storage.settings.recognition.minFaces, 1);

    await storage.resetFaceData();
    expect(storage.settings.recognition.minFaces, 1);

    await storage.close();
    await storage.close();
  });

  test('Given a stored face When it changes Then the face and person watches emit', () async {
    final folder = Directory.systemTemp.createTempSync('phloreto_storage_isolate_watch_');
    addTearDown(() => folder.deleteSync(recursive: true));

    final storage = await Storage.open(
      folderPath: folder.path,
      pipeline: testPipeline,
      recognition: testRecognition(minFaces: 1),
    );
    addTearDown(storage.close);

    await storage.saveImageResult(
      relativePath: 'a.jpg',
      width: 100,
      height: 100,
      sizeBytes: 100,
      mtimeMs: 1000,
      detectedFaces: [newFace()],
    );

    final events = StreamIterator(storage.watchFacesForImage('a.jpg'));
    addTearDown(events.cancel);

    expect(await events.moveNext(), isTrue);
    final first = events.current.single;
    final personId = first.personId!;
    expect(first.person?.avatar?.imageRelativePath, 'a.jpg');

    final image = await storage.imageByRelativePath('a.jpg');
    expect(image?.faceCount, 1);
    final persons = await storage.watchPersons().first;
    expect(persons, hasLength(1));
    expect(persons.single.avatar?.imageRelativePath, 'a.jpg');
    expect((await storage.personById(personId))?.id, personId);

    final images = await storage.imageNeighboursForPerson(personId, 'a.jpg');
    expect(images, hasLength(1));
    expect(images.single.relativePath, 'a.jpg');

    await expectLater(storage.setPersonAvatar(personId, 999999), throwsA(isA<StorageException>()));

    await storage.renamePerson(personId, 'Alice');

    expect(await events.moveNext(), isTrue);
    expect(events.current.single.person?.name, 'Alice');
  });

  test('Given a stored library When stats run Then stats and index invalidation are reflected', () async {
    final folder = Directory.systemTemp.createTempSync('phloreto_storage_isolate_stats_');
    addTearDown(() => folder.deleteSync(recursive: true));

    final storage = await Storage.open(
      folderPath: folder.path,
      pipeline: testPipeline,
      recognition: testRecognition(minFaces: 1),
    );
    addTearDown(storage.close);

    await storage.saveImageResult(
      relativePath: 'a.jpg',
      width: 100,
      height: 100,
      sizeBytes: 100,
      mtimeMs: 1000,
      detectedFaces: [newFace()],
    );
    await storage.markScanComplete();

    final stats = await storage.stats();
    expect(stats.faceCount, 1);
    expect(stats.personCount, 1);
    expect(stats.namedPersonCount, 0);
    expect(stats.databaseBytes, greaterThan(0));
    expect(stats.indexBytes, greaterThan(0));

    final indexFile = File(p.join(folder.path, storageDirectoryName, vectorIndexFileName));
    expect(indexFile.existsSync(), isTrue);

    await storage.invalidateVectorIndex();
    expect(indexFile.existsSync(), isFalse);
    expect((await storage.stats()).indexBytes, 0);
  });

  test('Given a stored library When the database is deleted Then it reopens', () async {
    final folder = Directory.systemTemp.createTempSync('phloreto_storage_isolate_delete_');
    addTearDown(() => folder.deleteSync(recursive: true));

    final storage = await Storage.open(
      folderPath: folder.path,
      pipeline: testPipeline,
      recognition: testRecognition(minFaces: 1),
    );
    addTearDown(storage.close);

    await storage.saveImageResult(
      relativePath: 'a.jpg',
      width: 100,
      height: 100,
      sizeBytes: 100,
      mtimeMs: 1000,
      detectedFaces: [newFace()],
    );
    await storage.markScanComplete();
    await storage.updateSettings(recognition: testRecognition(minFaces: 7));
    expect((await storage.stats()).faceCount, 1);

    await storage.deleteDatabase();

    expect(storage.settings.recognition.minFaces, 7);
    expect(await storage.watchImages().first, isEmpty);
    final stats = await storage.stats();
    expect(stats.faceCount, 0);
    expect(stats.personCount, 0);
    expect(stats.indexBytes, 0);

    await storage.saveImageResult(
      relativePath: 'b.jpg',
      width: 100,
      height: 100,
      sizeBytes: 100,
      mtimeMs: 1000,
      detectedFaces: const [],
    );
    expect((await storage.imageByRelativePath('b.jpg'))?.relativePath, 'b.jpg');
  });

  test('Given active watches When the database is deleted and reopened Then the watches stay alive', () async {
    final folder = Directory.systemTemp.createTempSync('phloreto_storage_isolate_delete_watch_');
    addTearDown(() => folder.deleteSync(recursive: true));

    final storage = await Storage.open(
      folderPath: folder.path,
      pipeline: testPipeline,
      recognition: testRecognition(minFaces: 1),
    );
    addTearDown(storage.close);

    await storage.saveImageResult(
      relativePath: 'a.jpg',
      width: 100,
      height: 100,
      sizeBytes: 100,
      mtimeMs: 1000,
      detectedFaces: [newFace()],
    );

    final events = StreamIterator(storage.watchPersons());
    addTearDown(events.cancel);

    expect(await events.moveNext(), isTrue);
    expect(events.current, hasLength(1));

    await storage.deleteDatabase();

    expect(await events.moveNext(), isTrue);
    expect(events.current, isEmpty);

    await storage.saveImageResult(
      relativePath: 'b.jpg',
      width: 100,
      height: 100,
      sizeBytes: 100,
      mtimeMs: 2000,
      detectedFaces: [newFace()],
    );

    expect(await events.moveNext(), isTrue);
    expect(events.current, hasLength(1));
  });

  test('Given a stored person When their images are watched Then the watch emits them', () async {
    final folder = Directory.systemTemp.createTempSync('phloreto_storage_isolate_person_watch_');
    addTearDown(() => folder.deleteSync(recursive: true));

    final storage = await Storage.open(
      folderPath: folder.path,
      pipeline: testPipeline,
      recognition: testRecognition(minFaces: 1),
    );
    addTearDown(storage.close);

    await storage.saveImageResult(
      relativePath: 'a.jpg',
      width: 100,
      height: 100,
      sizeBytes: 100,
      mtimeMs: 1000,
      detectedFaces: [newFace()],
    );
    final personId = (await storage.watchFacesForImage('a.jpg').first).single.personId!;

    final personEvents = StreamIterator(storage.watchPerson(personId));
    final imageEvents = StreamIterator(storage.watchImagesForPerson(personId));
    addTearDown(personEvents.cancel);
    addTearDown(imageEvents.cancel);

    expect(await personEvents.moveNext(), isTrue);
    expect(personEvents.current?.id, personId);
    expect(await imageEvents.moveNext(), isTrue);
    expect(imageEvents.current.map((image) => image.relativePath), ['a.jpg']);

    await storage.renamePerson(personId, 'Alice');
    var person = personEvents.current;
    while (person?.name != 'Alice') {
      expect(await personEvents.moveNext(), isTrue);
      person = personEvents.current;
    }
    expect(person?.id, personId);

    await storage.saveImageResult(
      relativePath: 'b.jpg',
      width: 100,
      height: 100,
      sizeBytes: 100,
      mtimeMs: 2000,
      detectedFaces: [newFace(axis: 2)],
    );
    final bFace = (await storage.watchFacesForImage('b.jpg').first).single;
    await storage.assignFaceToPerson(bFace.id, personId);

    var images = imageEvents.current;
    while (images.length < 2) {
      expect(await imageEvents.moveNext(), isTrue);
      images = imageEvents.current;
    }
    expect(images.map((image) => image.relativePath), containsAll(['a.jpg', 'b.jpg']));
  });

  test('Given stored images When the image watch starts Then it emits every image', () async {
    final folder = Directory.systemTemp.createTempSync('phloreto_storage_isolate_images_');
    addTearDown(() => folder.deleteSync(recursive: true));

    final storage = await Storage.open(
      folderPath: folder.path,
      pipeline: testPipeline,
      recognition: testRecognition(minFaces: 1),
    );
    addTearDown(storage.close);

    await storage.saveImageResult(
      relativePath: 'a.jpg',
      width: 100,
      height: 100,
      sizeBytes: 100,
      mtimeMs: 1000,
      detectedFaces: [newFace()],
    );

    final events = StreamIterator(storage.watchImages());
    addTearDown(events.cancel);

    expect(await events.moveNext(), isTrue);
    final first = events.current.single;
    expect(first.relativePath, 'a.jpg');
    expect(first.faceCount, 1);

    await storage.saveImageResult(
      relativePath: 'b.jpg',
      width: 200,
      height: 150,
      sizeBytes: 200,
      mtimeMs: 2000,
      detectedFaces: const [],
    );

    expect(await events.moveNext(), isTrue);
    expect(events.current.map((image) => image.relativePath), ['a.jpg', 'b.jpg']);
  });
}
