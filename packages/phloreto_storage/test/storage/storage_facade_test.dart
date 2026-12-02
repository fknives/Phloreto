import 'dart:io';

import 'package:phloreto_storage/phloreto_storage.dart';
import 'package:test/test.dart';

import '../helpers.dart';

void main() {
  configureSqliteForTests();

  late Directory folder;
  late Storage storage;

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('phloreto_storage_facade_');
    storage = await Storage.open(
      folderPath: folder.path,
      pipeline: testPipeline,
      recognition: testRecognition(minFaces: 1),
    );
  });

  tearDown(() async {
    await storage.close();
    if (folder.existsSync()) folder.deleteSync(recursive: true);
  });

  test('Given a valid library When images are scanned Then plans and saved images are returned', () async {
    final plan = await storage.planScan([stampFor('a.jpg'), stampFor('b.jpg')]);
    expect(plan.pathsToScan, containsAll(['a.jpg', 'b.jpg']));

    await _saveImage(storage, 'a.jpg');

    final image = await storage.imageByRelativePath('a.jpg');
    expect(image?.relativePath, 'a.jpg');
    expect(image?.faceCount, 1);
    expect(image?.isProcessed, isTrue);
  });

  test('Given stored faces When people are changed Then the person and image queries reflect them', () async {
    await _saveImage(storage, 'a.jpg');
    final aFace = (await storage.watchFacesForImage('a.jpg').first).single;
    final personId = aFace.personId!;

    await storage.setPersonPinned(personId, true);
    expect((await storage.watchPersons().first).single.isPinned, isTrue);

    await _saveImage(storage, 'b.jpg', face: newFace(axis: 1), mtimeMs: 2000);
    final bFace = (await storage.watchFacesForImage('b.jpg').first).single;

    final created = await storage.createPersonForFace(bFace.id, name: 'Alice');
    expect(created.name, 'Alice');

    await storage.mergePersons(sourcePersonIds: [created.id], targetPersonId: personId);
    await storage.assignFaceToPerson(bFace.id, personId);

    expect((await storage.personById(personId))?.name, 'Alice');
    expect(await storage.imageNeighboursForPerson(personId, 'a.jpg'), hasLength(2));
    expect(await storage.watchImages().first, hasLength(2));
    expect(await storage.watchPerson(personId).first, isNotNull);
    expect(await storage.watchImagesForPerson(personId).first, hasLength(2));
  });

  test('Given stored faces When maintenance runs Then stats and the vector index reflect the changes', () async {
    await _saveImage(storage, 'a.jpg');

    await storage.recluster();
    await storage.markScanComplete();
    await storage.invalidateVectorIndex();

    final stats = await storage.stats();
    expect(stats.faceCount, 1);
    expect(stats.personCount, 1);
    expect(stats.indexBytes, 0);
  });

  test('Given stored data When settings change and data resets Then the library is cleared', () async {
    await _saveImage(storage, 'a.jpg');

    await storage.updateSettings(recognition: testRecognition(minFaces: 2));
    await storage.resetFaceData();
    expect((await storage.stats()).faceCount, 0);

    await storage.deleteDatabase();
    expect(await storage.watchImages().first, isEmpty);
  });

  test('Given a closed storage When requests are made Then they fail and watches emit errors', () async {
    await storage.close();

    Future<void> expectClosed(Future<Object?> future) async {
      await expectLater(future, throwsA(isA<StorageException>()));
    }

    await expectClosed(storage.updateSettings());
    await expectClosed(storage.markScanComplete());
    await expectClosed(storage.recluster());
    await expectClosed(storage.resetFaceData());
    await expectClosed(storage.stats());
    await expectClosed(storage.invalidateVectorIndex());
    await expectClosed(storage.deleteDatabase());
    await expectClosed(storage.imageByRelativePath('a.jpg'));
    await expectClosed(storage.planScan(const []));
    await expectClosed(
      storage.saveImageResult(
        relativePath: 'a.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: const [],
      ),
    );
    await expectClosed(storage.personById(1));
    await expectClosed(storage.imageNeighboursForPerson(1, 'a.jpg'));
    await expectClosed(storage.renamePerson(1, 'Alice'));
    await expectClosed(storage.setPersonPinned(1, true));
    await expectClosed(storage.setPersonAvatar(1, null));
    await expectClosed(storage.mergePersons(sourcePersonIds: const [], targetPersonId: 1));
    await expectClosed(storage.assignFaceToPerson(1, 1));
    await expectClosed(storage.createPersonForFace(1, name: 'Alice'));

    await expectLater(storage.watchFacesForImage('a.jpg'), emitsError(isA<StorageException>()));
    await expectLater(storage.watchImages(), emitsError(isA<StorageException>()));
    await expectLater(storage.watchPersons(), emitsError(isA<StorageException>()));
    await expectLater(storage.watchPerson(1), emitsError(isA<StorageException>()));
    await expectLater(storage.watchImagesForPerson(1), emitsError(isA<StorageException>()));

    await storage.close();
  });
}

Future<void> _saveImage(Storage storage, String path, {NewFace? face, int mtimeMs = 1000}) async {
  await storage.saveImageResult(
    relativePath: path,
    width: 100,
    height: 100,
    sizeBytes: mtimeMs == 1000 ? 100 : 200,
    mtimeMs: mtimeMs,
    detectedFaces: [face ?? newFace()],
  );
}
