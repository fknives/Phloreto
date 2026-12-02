import 'dart:io';

import 'package:phloreto_storage/phloreto_storage.dart';
import 'package:phloreto_storage/src/isolate/worker_requests.dart';
import 'package:phloreto_storage/src/isolate/worker_responses.dart';
import 'package:test/test.dart';

import '../helpers.dart';
import 'storage_worker_harness.dart';

void main() {
  configureSqliteForTests();

  late Directory folder;
  late StorageWorkerHarness worker;

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('phloreto_storage_worker_');
    worker = await StorageWorkerHarness.start();
  });

  tearDown(() async {
    await worker.close();
    if (folder.existsSync()) folder.deleteSync(recursive: true);
  });

  Future<StorageReady> initialize() async {
    final response = await worker.initialize(
      folderPath: folder.path,
      pipeline: testPipeline,
      recognition: testRecognition(minFaces: 1),
    );
    expect(response, isA<StorageReady>());
    return response as StorageReady;
  }

  test('Given valid settings When initialized Then the worker reports ready', () async {
    final ready = await initialize();

    expect(ready.settings.pipeline, testPipeline);
    expect(ready.settings.recognition.minFaces, 1);
  });

  test('Given an uninitialized worker When a request arrives Then it reports a startup error', () async {
    worker.send(const StorageStatsRequest(1));

    final error = await _next<StorageWorkerStartupError>(worker);
    expect(error.error.kind, RemoteErrorKind.unexpected);
    expect(error.error.message, contains('before initialization'));
  });

  test('Given an initialized worker When initialized again Then it reports a startup error', () async {
    await initialize();

    final response = await worker.initialize(
      folderPath: folder.path,
      pipeline: testPipeline,
      recognition: testRecognition(minFaces: 1),
    );

    expect(response, isA<StorageWorkerStartupError>());
  });

  test('Given an unrecognized message When it arrives Then the worker reports a failure', () async {
    await initialize();

    worker.send('not a storage message');

    final failure = await _next<StorageWorkerFailure>(worker);
    expect(failure.error.kind, RemoteErrorKind.unexpected);
    expect(failure.error.message, contains('Unrecognized storage worker message'));
  });

  test('Given the less-used request types When dispatched Then they reach the database', () async {
    await initialize();

    await _saveImage(worker, 'a.jpg');

    worker.send(PlanScanRequest(2, [stampFor('a.jpg'), stampFor('b.jpg')]));
    final plan = await _next<PlanScanResponse>(worker);
    expect(plan.plan.pathsToScan, contains('b.jpg'));

    worker.send(const ReclusterRequest(3));
    await _next<StorageVoidResponse>(worker);

    worker.send(const ImageByRelativePathRequest(4, 'a.jpg'));
    final image = await _next<ImageByRelativePathResponse>(worker);
    expect(image.image?.relativePath, 'a.jpg');

    worker.send(const WatchStartRequest(5, 'a.jpg'));
    final faceEvent = await _next<StorageWatchEvent>(worker);
    final face = faceEvent.faces.single;

    worker.send(CreatePersonForFaceRequest(6, face.id, 'Alice'));
    final created = await _next<PersonResponse>(worker);
    expect(created.person?.name, 'Alice');
    expect(created.person?.isPinned, isTrue);

    worker.send(SetPersonPinnedRequest(7, created.person!.id, true));
    await _next<StorageVoidResponse>(worker);

    await _saveImage(worker, 'b.jpg', face: newFace(axis: 1));

    worker.send(const WatchStartRequest(8, 'b.jpg'));
    final otherEvent = await _next<StorageWatchEvent>(worker);
    final otherFace = otherEvent.faces.single;
    final otherPersonId = otherFace.personId!;

    worker.send(MergePersonsRequest(9, [otherPersonId], created.person!.id));
    await _next<StorageVoidResponse>(worker);

    worker.send(AssignFaceToPersonRequest(10, otherFace.id, created.person!.id));
    await _next<StorageVoidResponse>(worker);

    worker.send(ImageNeighboursForPersonRequest(11, created.person!.id, 'a.jpg', ImageSortOrder.name));
    final images = await _next<ImageNeighboursForPersonResponse>(worker);
    expect(images.images.map((image) => image.relativePath), ['a.jpg', 'b.jpg']);

    worker.send(PersonByIdRequest(12, created.person!.id));
    final person = await _next<PersonResponse>(worker);
    expect(person.person?.name, 'Alice');

    worker.send(MarkScanCompleteRequest(13));
    await _next<StorageVoidResponse>(worker);

    worker.send(const InvalidateVectorIndexRequest(14));
    await _next<StorageVoidResponse>(worker);
  });

  test('Given every watch type When started Then each emits and can be cancelled', () async {
    await initialize();
    await _saveImage(worker, 'a.jpg');

    worker.send(const WatchStartRequest(20, 'a.jpg'));
    final faces = await _next<StorageWatchEvent>(worker);
    final personId = faces.faces.single.personId!;

    worker.send(const WatchImagesStartRequest(21));
    await _next<StorageImagesWatchEvent>(worker);

    worker.send(const WatchPersonsStartRequest(22));
    await _next<StoragePersonsWatchEvent>(worker);

    worker.send(WatchPersonStartRequest(23, personId));
    await _next<StoragePersonWatchEvent>(worker);

    worker.send(WatchPersonImagesStartRequest(24, personId, ImageSortOrder.newest));
    await _next<StoragePersonImagesWatchEvent>(worker);

    for (final id in [20, 21, 22, 23, 24, 999]) {
      worker.send(WatchCancelRequest(id));
    }

    worker.send(const StorageStatsRequest(25));
    await _next<StorageStatsResponse>(worker);
  });

  test('Given active watches When the worker closes Then they receive done before stopped', () async {
    await initialize();
    await _saveImage(worker, 'a.jpg');

    worker.send(const WatchImagesStartRequest(30));
    await _next<StorageImagesWatchEvent>(worker);

    worker.send(const CloseRequest(31));
    await _next<StorageWatchDone>(worker);
    await _next<StorageStopped>(worker);
  });

  test('Given every watch type When the database is reopened Then the watches restart', () async {
    await initialize();
    await _saveImage(worker, 'a.jpg');

    worker.send(const WatchStartRequest(40, 'a.jpg'));
    final faces = await _next<StorageWatchEvent>(worker);
    final personId = faces.faces.single.personId!;

    worker.send(const WatchImagesStartRequest(41));
    await _next<StorageImagesWatchEvent>(worker);

    worker.send(const WatchPersonsStartRequest(42));
    await _next<StoragePersonsWatchEvent>(worker);

    worker.send(WatchPersonStartRequest(43, personId));
    await _next<StoragePersonWatchEvent>(worker);

    worker.send(WatchPersonImagesStartRequest(44, personId, ImageSortOrder.name));
    await _next<StoragePersonImagesWatchEvent>(worker);

    worker.send(DeleteDatabaseRequest(45, folder.path));
    await _next<StorageVoidResponse>(worker);

    worker.send(const StorageStatsRequest(46));
    final stats = await _next<StorageStatsResponse>(worker);
    expect(stats.stats.faceCount, 0);
  });
}

Future<T> _next<T>(StorageWorkerHarness worker) async {
  while (true) {
    final message = await worker.next();
    if (message is T) return message;
  }
}

Future<void> _saveImage(StorageWorkerHarness worker, String path, {NewFace? face}) async {
  worker.send(
    SaveImageResultRequest(
      1,
      relativePath: path,
      width: 100,
      height: 100,
      sizeBytes: 100,
      mtimeMs: 1000,
      detectedFaces: [face ?? newFace()],
    ),
  );
  await _next<SaveImageResultResponse>(worker);
}
