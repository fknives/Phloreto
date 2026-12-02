import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:phloreto_storage/phloreto_storage.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:test/test.dart';

import '../helpers.dart';

void main() {
  configureSqliteForTests();

  group('open and settings', () {
    test('Given a new database When opened Then it creates the schema and initial settings row', () async {
      final database = await openTestStorage();
      addTearDown(database.close);

      final tables = <String>{
        for (final row
            in await database
                .customSelect(
                  "SELECT name FROM sqlite_master "
                  "WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
                )
                .get())
          row.read<String>('name'),
      };
      expect(tables, containsAll(<String>{'settings', 'images', 'persons', 'faces'}));

      expect(database.settings.pipeline, testPipeline);
    });

    test(
      'Given existing settings When updateSettings is called Then it classifies pipeline and cluster changes',
      () async {
        final database = await openTestStorage();
        addTearDown(database.close);

        final clusterChange = await database.updateSettings(
          recognition: database.settings.recognition.copyWith(maxDistance: 0.6),
        );
        expect(clusterChange.pipelineChanged, isFalse);
        expect(clusterChange.clusterChanged, isTrue);
        expect(database.settings.recognition.maxDistance, 0.6);

        final pipelineChange = await database.updateSettings(
          recognition: database.settings.recognition.copyWith(minScore: 0.8),
        );
        expect(pipelineChange.pipelineChanged, isTrue);
        expect(database.settings.recognition.minScore, 0.8);
      },
    );

    test('Given proposed settings When changeFor is called Then nothing is written', () async {
      final database = await openTestStorage();
      addTearDown(database.close);

      final preview = database.settings.changeFor(recognition: database.settings.recognition.copyWith(minFaces: 5));
      expect(preview.clusterChanged, isTrue);
      expect(database.settings.recognition.minFaces, testRecognition().minFaces);
    });

    test('Given an injected clock When rows are written Then they use its timestamps', () async {
      final clock = TestClock(1000);
      final database = await openTestStorage(clock: clock);
      addTearDown(database.close);

      final image = await database.saveImageResult(
        relativePath: 'a.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [newFace()],
      );
      expect(image.processedAt, 1000);
      expect(image.lastSeenAt, 1000);

      clock.advance(const Duration(seconds: 5));
      await database.planScan([stampFor('a.jpg')]);

      final updated = await database.imageByRelativePath('a.jpg');
      expect(updated!.lastSeenAt, 6000);
    });

    test('Given a file database When reopened Then it is idempotent and keeps settings', () async {
      final folder = Directory.systemTemp.createTempSync('phloreto_storage_open_');
      addTearDown(() => folder.deleteSync(recursive: true));

      final first = await Storage.open(folderPath: folder.path, pipeline: testPipeline, recognition: testRecognition());
      await first.close();

      final second = await Storage.open(
        folderPath: folder.path,
        pipeline: testPipeline,
        recognition: testRecognition(),
      );
      addTearDown(second.close);

      expect(second.settings.pipeline, testPipeline);
    });

    test('Given saved faces When reopened Then the vector index is reused', () async {
      final folder = Directory.systemTemp.createTempSync('phloreto_storage_index_');
      addTearDown(() => folder.deleteSync(recursive: true));

      final first = await Storage.open(
        folderPath: folder.path,
        pipeline: testPipeline,
        recognition: testRecognition(minFaces: 1),
      );
      await first.saveImageResult(
        relativePath: 'a.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [
          vectorFace([1, 0, 0, 0]),
        ],
      );
      await first.close();

      final indexFile = File(p.join(folder.path, storageDirectoryName, vectorIndexFileName));
      expect(await indexFile.exists(), isTrue);

      final second = await Storage.open(
        folderPath: folder.path,
        pipeline: testPipeline,
        recognition: testRecognition(minFaces: 1),
      );
      addTearDown(second.close);

      await second.saveImageResult(
        relativePath: 'b.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [
          vectorFace([0.8, 0.6, 0, 0]),
        ],
      );

      final people = await second.watchPersons().first;
      expect(people, hasLength(1));
      final images = await second.watchImagesForPerson(people.single.id).first;
      expect(images.map((image) => image.relativePath).toSet(), {'a.jpg', 'b.jpg'});
    });

    test('Given new index entries When markScanComplete runs Then the index is persisted', () async {
      final folder = Directory.systemTemp.createTempSync('phloreto_storage_index_complete_');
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
        detectedFaces: [
          vectorFace([1, 0, 0, 0]),
        ],
      );

      // Nothing is persisted per image, remove any file the initial build wrote so the assertion only proves markScanComplete saved it.
      final indexFile = File(p.join(folder.path, storageDirectoryName, vectorIndexFileName));
      if (await indexFile.exists()) await indexFile.delete();

      await storage.markScanComplete();

      expect(await indexFile.exists(), isTrue);
    });

    test('Given a stored face When assigned Then it creates a person through the worker', () async {
      final folder = Directory.systemTemp.createTempSync('phloreto_storage_assign_');
      addTearDown(() => folder.deleteSync(recursive: true));

      final storage = await Storage.open(
        folderPath: folder.path,
        pipeline: testPipeline,
        recognition: testRecognition(minFaces: 2),
      );
      addTearDown(storage.close);

      await storage.saveImageResult(
        relativePath: 'a.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [newFace(), newFace(axis: 1, x1: 20, x2: 30)],
      );
      final faces = await storage.watchFacesForImage('a.jpg').first;
      expect(faces.map((face) => face.personId), everyElement(isNull));

      final person = await storage.createPersonForFace(faces[0].id, name: 'Alice');
      expect(person.name, 'Alice');
      expect(person.isPinned, isTrue);

      await storage.assignFaceToPerson(faces[1].id, person.id);

      final updated = await storage.watchFacesForImage('a.jpg').first;
      expect(updated.map((face) => face.personId), everyElement(person.id));
      expect((await storage.personById(person.id))!.name, 'Alice');
    });

    test('Given a persisted index When resetFaceData runs Then the vector index is removed', () async {
      final folder = Directory.systemTemp.createTempSync('phloreto_storage_index_reset_');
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
        detectedFaces: [
          vectorFace([1, 0, 0, 0]),
        ],
      );

      final indexFile = File(p.join(folder.path, storageDirectoryName, vectorIndexFileName));
      await storage.close();
      expect(await indexFile.exists(), isTrue);

      final reopened = await Storage.open(
        folderPath: folder.path,
        pipeline: testPipeline,
        recognition: testRecognition(minFaces: 1),
      );
      addTearDown(reopened.close);

      await reopened.resetFaceData();
      expect(await indexFile.exists(), isFalse);
    });

    test('Given a persisted index When the pipeline changes Then the vector index is removed', () async {
      final folder = Directory.systemTemp.createTempSync('phloreto_storage_index_pipeline_');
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
        detectedFaces: [
          vectorFace([1, 0, 0, 0]),
        ],
      );
      await storage.close();

      final indexFile = File(p.join(folder.path, storageDirectoryName, vectorIndexFileName));
      expect(await indexFile.exists(), isTrue);

      final reopened = await Storage.open(
        folderPath: folder.path,
        pipeline: testPipeline,
        recognition: testRecognition(minFaces: 1),
      );
      addTearDown(reopened.close);

      final change = await reopened.updateSettings(
        pipeline: const PipelineIdentity(
          detectorModel: 'yunet_2023mar',
          detectorVersion: 'test-2',
          recognizerModel: 'sface_2021dec',
          recognizerVersion: 'test-1',
          embeddingDim: 4,
          alignVersion: 1,
        ),
      );

      expect(change.pipelineChanged, isTrue);
      expect(await indexFile.exists(), isFalse);
    });

    test('Given a foreign database When opened Then it is refused', () async {
      final folder = Directory.systemTemp.createTempSync('phloreto_storage_foreign_');
      addTearDown(() => folder.deleteSync(recursive: true));

      final dataDir = Directory('${folder.path}${Platform.pathSeparator}.phloreto')..createSync(recursive: true);
      final db = sqlite.sqlite3.open('${dataDir.path}${Platform.pathSeparator}phloreto.db');
      db.execute('CREATE TABLE something (id INTEGER PRIMARY KEY)');
      db.close();

      await expectLater(
        Storage.open(folderPath: folder.path, pipeline: testPipeline, recognition: testRecognition()),
        throwsA(isA<NotAPhloretoStorageException>()),
      );
    });
  });
}
