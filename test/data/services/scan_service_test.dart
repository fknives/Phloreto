import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/data/services/scan_service_impl.dart';
import 'package:phloreto/data/sources/sources.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/platform/noop_app_log.dart';
import 'package:phloreto_face_detection/face_detection.dart';

import '../../support/fake_detector.dart';
import '../../support/fake_storage.dart';
import '../../support/library_fakes.dart';

void main() {
  late FakeLibraryRepository library;
  late FakeStorage storage;
  late FakeStorageOpener opener;
  late FakeDetector detector;
  late LibrarySession session;
  late List<ScanProgress> progress;
  late int detectorCalls;

  late ScanService sut;

  setUp(() {
    library = FakeLibraryRepository(snapshot: _snapshot);
    storage = FakeStorage();
    opener = FakeStorageOpener(storage);
    detector = FakeDetector();
    detectorCalls = 0;
    session = LibrarySession(openStorage: opener.call, log: NoopAppLog());
    sut = ScanServiceImpl(
      library,
      session,
      detectorFactory: (_) {
        detectorCalls++;
        return detector;
      },
    );
    progress = [];

    addTearDown(sut.dispose);
    addTearDown(storage.dispose);
    addTearDown(library.dispose);
    addTearDown(sut.updates.listen(progress.add).cancel);
  });

  group('start', () {
    test('Given pending images When the scan starts Then results are saved and totals are reported', () async {
      detector.events = [
        _scanned(faces: [_face(), _face(), _face()]),
      ];

      final result = await sut.start();
      await pumpEventQueue();

      expect(result.isOk, isTrue);
      expect(detector.paths, ['/photos/b.jpg']);
      expect(storage.savedPaths, ['b.jpg']);
      expect(storage.markedComplete, isTrue);
      expect(library.refreshCalls, 2); // before the scan and once it ends

      expect(progress.map((update) => update.phase), [ScanPhase.running, ScanPhase.running, ScanPhase.completed]);
      final completed = progress.last;
      expect(completed.total, 2);
      expect(completed.processed, 2);
      // 2 faces on the untouched image plus 3 on the rescanned one.
      expect(completed.faces, 5);
    });

    test('Given no pending images When the scan starts Then it completes without a detector', () async {
      library.refreshResult = Ok(_snapshot.copyWith(pendingScanPaths: const []));

      final result = await sut.start();
      await pumpEventQueue();

      expect(result.isOk, isTrue);
      expect(detectorCalls, 0);
      expect(storage.savedPaths, isEmpty);
      expect(library.refreshCalls, 1);
      expect(progress.single.phase, ScanPhase.completed);
      expect(progress.single.faces, 2);
    });

    test('Given a library refresh failure When the scan starts Then the failure is returned', () async {
      const failure = StorageFailure(AppFailureReason.couldNotPrepareLibrary);
      library.refreshResult = const Err(failure);

      final result = await sut.start();

      expect(result.failureOrNull, same(failure));
      expect(detectorCalls, 0);
      expect(progress, isEmpty);
    });

    test('Given a disposed service When the scan starts Then a closed failure is returned', () async {
      await sut.dispose();

      final result = await sut.start();

      expect(result.failureOrNull, isA<ScanFailure>());
      expect((result.failureOrNull! as ScanFailure).reason, AppFailureReason.scanServiceClosed);
    });

    test('Given a running scan When another scan starts Then it is rejected', () async {
      final events = StreamController<ScanEvent>();
      addTearDown(events.close);
      detector.eventStream = events.stream;

      await sut.start();
      final second = await sut.start();

      expect(second.failureOrNull, isA<ScanFailure>());
      expect((second.failureOrNull! as ScanFailure).reason, AppFailureReason.scanAlreadyRunning);
      expect(detector.processCalls, 1);

      await events.close();
      await pumpEventQueue();
    });

    test('Given a face-processing start failure When the scan starts Then the start failure is mapped', () async {
      const error = FaceProcessingException('boom', code: FaceProcessingErrorCode.detection);
      detector.processError = error;

      final result = await sut.start();

      expect(result.failureOrNull, isA<ScanFailure>());
      final failure = result.failureOrNull! as ScanFailure;
      expect(failure.reason, AppFailureReason.couldNotStartScan);
      expect(failure.cause, same(error));
      expect(failure.stackTrace, isNotNull);
    });

    test('Given an unexpected start failure When the scan starts Then the start failure is mapped', () async {
      final error = StateError('boom');
      detector.processError = error;

      final result = await sut.start();

      expect(result.failureOrNull, isA<ScanFailure>());
      final failure = result.failureOrNull! as ScanFailure;
      expect(failure.reason, AppFailureReason.couldNotStartScan);
      expect(failure.cause, same(error));
      expect(failure.stackTrace, isNotNull);
    });
  });

  group('library lifecycle', () {
    setUp(() async {
      library.refreshResult = Ok(_snapshot.copyWith(pendingScanPaths: const []));
      await sut.start();
      await pumpEventQueue();
      expect(progress.last.phase, ScanPhase.completed);
    });

    test('Given a completed scan When the folder changes Then idle progress is emitted', () async {
      library.emit(_snapshot.copyWith(folderPath: '/other'));

      await pumpEventQueue();

      expect(progress.last.phase, ScanPhase.idle);
    });

    test('Given a completed scan When the library closes Then idle progress is emitted', () async {
      library.emit(null);

      await pumpEventQueue();

      expect(progress.last.phase, ScanPhase.idle);
    });

    test('Given a completed scan When the same folder refreshes Then the completed progress is kept', () async {
      library.emit(_snapshot);

      await pumpEventQueue();

      expect(progress.last.phase, ScanPhase.completed);
    });
  });

  group('running scan library change', () {
    test('Given a running scan When the folder changes Then it is cancelled and stale results are ignored', () async {
      final events = StreamController<ScanEvent>();
      addTearDown(events.close);
      detector.eventStream = events.stream;

      await sut.start();
      await pumpEventQueue();
      expect(progress.last.phase, ScanPhase.running);

      library.emit(_snapshot.copyWith(folderPath: '/other'));
      await pumpEventQueue();

      expect(detector.cancelledScanIds, [1]);
      expect(progress.last.phase, ScanPhase.idle);

      events.add(_scanned());
      await pumpEventQueue();

      expect(progress.last.phase, ScanPhase.idle);
      expect(storage.savedPaths, isEmpty);
    });
  });

  group('consume', () {
    test('Given a failed item When the scan ends Then it completes with a warning', () async {
      detector.events = [
        _scanned(error: const FaceProcessingException('decode', code: FaceProcessingErrorCode.imageDecode)),
      ];

      await sut.start();
      await pumpEventQueue();

      expect(storage.savedPaths, isEmpty);
      expect(storage.markedComplete, isFalse);
      expect(progress.last.phase, ScanPhase.completed);
      expect(progress.last.failed, 1);
      expect(progress.last.warningFailures, 1);
      expect(progress.last.faces, 2);
    });

    test('Given a storage save failure When the scan ends Then it completes with a warning', () async {
      detector.events = [
        _scanned(faces: [_face()]),
      ];
      storage.saveImageError = StateError('save failed');

      await sut.start();
      await pumpEventQueue();

      expect(storage.markedComplete, isFalse);
      expect(progress.last.phase, ScanPhase.completed);
      expect(progress.last.failed, 1);
      expect(progress.last.warningFailures, 1);
    });

    test('Given a detector failure event When the scan ends Then it reports the failed phase', () async {
      detector.events = [
        const ScanFailed(error: FaceProcessingException('failed', code: FaceProcessingErrorCode.unexpected)),
      ];

      await sut.start();
      await pumpEventQueue();

      expect(storage.markedComplete, isFalse);
      expect(progress.last.phase, ScanPhase.failed);
      expect(progress.last.error, AppFailureReason.scanStoppedUnexpectedly);
    });

    test('Given a detector stream error When the scan ends Then it reports the failed phase', () async {
      detector.eventStream = Stream.error(StateError('stream failed'));

      await sut.start();
      await pumpEventQueue();

      expect(progress.last.phase, ScanPhase.failed);
      expect(progress.last.error, AppFailureReason.scanStoppedUnexpectedly);
    });
  });

  group('cancel', () {
    test('Given a running scan When cancelAndWait is called Then the worker and run finish', () async {
      final events = StreamController<ScanEvent>();
      addTearDown(events.close);
      detector.eventStream = events.stream;
      await sut.start();

      await sut.cancel();
      expect(detector.cancelledScanIds, [1]);

      events.add(ScanCancelled(totalFiles: 1, successes: 0, failures: 0));
      await events.close();
      await sut.cancelAndWait();

      expect(progress.last.phase, ScanPhase.cancelled);
    });
  });

  group('dispose', () {
    test('Given a running scan When the service is disposed Then the worker is cancelled and disposed', () async {
      final events = StreamController<ScanEvent>();
      addTearDown(events.close);
      detector.eventStream = events.stream;
      await sut.start();

      await sut.dispose();

      expect(detector.cancelledScanIds, [1]);
      expect(detector.disposeCalls, 1);
      expect(detector.disposed, isTrue);

      await events.close();
      await pumpEventQueue();
    });

    test('Given a disposed service When dispose runs again Then it is a no-op', () async {
      detector.events = [_scanned()];
      await sut.start();
      await pumpEventQueue();

      await sut.dispose();
      await sut.dispose();

      expect(detector.disposeCalls, 1);
    });
  });

  group('worker', () {
    test('Given unchanged recognition settings When scans start twice Then the worker is reused', () async {
      detector.events = [_scanned()];

      await sut.start();
      await pumpEventQueue();
      await sut.start();
      await pumpEventQueue();

      expect(detector.processCalls, 2);
      expect(detector.disposeCalls, 0);
    });

    test('Given changed recognition settings When a scan starts Then the worker is replaced', () async {
      detector.events = [_scanned()];
      await sut.start();
      await pumpEventQueue();

      session.updateRecognition(const RecognitionConfig(nmsThreshold: 0.5));
      await sut.start();
      await pumpEventQueue();

      expect(detector.processCalls, 2);
      expect(detector.disposeCalls, 1);
    });
  });
}

ItemScanned _scanned({List<DetectedFace> faces = const [], FaceProcessingException? error}) {
  return ItemScanned(
    index: 0,
    total: 1,
    path: '/photos/b.jpg',
    faces: faces,
    imageWidth: 900,
    imageHeight: 700,
    error: error,
  );
}

DetectedFace _face() {
  return DetectedFace(box: const Rect.fromLTRB(1, 1, 5, 5), score: 0.9, embedding: Float32List.fromList([1, 0, 0, 0]));
}

const _snapshot = LibrarySnapshot(
  folderPath: '/photos',
  images: [
    LibraryImage(
      relativePath: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
      name: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
      subdirectory: '',
      sizeBytes: 100,
      mtimeMs: 1,
      width: 800,
      height: 600,
      faceCount: 2,
      outcome: ImageProcessed(),
    ),
    LibraryImage(relativePath: 'b.jpg', name: 'b.jpg', subdirectory: '', sizeBytes: 100, mtimeMs: 2),
  ],
  unreadableDirectories: [],
  missingCount: 0,
  pendingScanPaths: ['b.jpg'],
);
