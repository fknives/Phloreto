import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_face_detection/face_detection.dart';
import 'package:phloreto_face_detection/src/isolate/worker_commands.dart';
import 'package:phloreto_face_detection/src/isolate/worker_response.dart';

import 'face_worker_harness.dart';
import 'fakes/support.dart';

Future<void> _initialize(FaceWorkerHarness harness) async {
  harness.send(initCommand());
  expect(await harness.next(), isA<WorkerReady>());
}

Future<List<WorkerResponse>> _scan(FaceWorkerHarness harness, List<String> paths, {int requestId = 1}) async {
  harness.send(WorkerCommand.scan(requestId: requestId, paths: paths));
  final responses = <WorkerResponse>[];

  while (true) {
    final response = await harness.next();
    responses.add(response);
    if (response is WorkerScanResult) return responses;
    if (response is WorkerError && response.requestId == requestId) return responses;
  }
}

void main() {
  test('Given the worker is not initialized Then scanning reports an error', () async {
    final harness = await FaceWorkerHarness.start(
      detectorFactory: FakeDetector.returning(const []),
      recognizerFactory: FakeRecognizer.returning(),
    );
    addTearDown(harness.close);

    final responses = await _scan(harness, const []);

    final error = responses.whereType<WorkerError>().single;
    expect(error.code, FaceProcessingErrorCode.detection);
    expect(responses.whereType<WorkerScanResult>(), isEmpty);
  });

  test('Given a missing file Then the item reports imageDecode', () async {
    final temp = await Directory.systemTemp.createTemp('phloreto_scan_missing_');
    addTearDown(() => temp.delete(recursive: true));
    final harness = await FaceWorkerHarness.start(
      detectorFactory: FakeDetector.returning(const []),
      recognizerFactory: FakeRecognizer.returning(),
    );
    addTearDown(harness.close);
    await _initialize(harness);

    final responses = await _scan(harness, ['${temp.path}/missing.jpg']);

    final item = responses.whereType<WorkerScanItem>().single;
    final result = responses.whereType<WorkerScanResult>().single;
    expect(item.errorCode, FaceProcessingErrorCode.imageDecode);
    expect(result.successes, 0);
    expect(result.failures, 1);
  });

  test('Given corrupt image bytes Then the item reports imageDecode', () async {
    final temp = await Directory.systemTemp.createTemp('phloreto_scan_corrupt_');
    addTearDown(() => temp.delete(recursive: true));
    final broken = File('${temp.path}/broken.jpg');
    await broken.writeAsString('not an image');
    final harness = await FaceWorkerHarness.start(
      detectorFactory: FakeDetector.returning(const []),
      recognizerFactory: FakeRecognizer.returning(),
    );
    addTearDown(harness.close);
    await _initialize(harness);

    final responses = await _scan(harness, [broken.path]);

    final item = responses.whereType<WorkerScanItem>().single;
    final result = responses.whereType<WorkerScanResult>().single;
    expect(item.errorCode, FaceProcessingErrorCode.imageDecode);
    expect(result.successes, 0);
    expect(result.failures, 1);
  });

  test('Given a valid image Then the item succeeds with the decoded dimensions', () async {
    final image = await writeTestImage();
    addTearDown(() => image.parent.delete(recursive: true));
    final harness = await FaceWorkerHarness.start(
      detectorFactory: FakeDetector.returning(const []),
      recognizerFactory: FakeRecognizer.returning(),
    );
    addTearDown(harness.close);
    await _initialize(harness);

    final responses = await _scan(harness, [image.path]);

    expect(responses.first, isA<WorkerScanStarted>());
    final decoded = responses.whereType<WorkerScanDecoded>().single;
    final item = responses.whereType<WorkerScanItem>().single;
    final result = responses.whereType<WorkerScanResult>().single;
    expect(decoded.imageWidth, 400);
    expect(decoded.imageHeight, 400);
    expect(item.errorCode, isNull);
    expect(item.faces, isEmpty);
    expect(result.successes, 1);
    expect(result.failures, 0);
  });

  test('Given a face that cannot be aligned Then the scan skips it', () async {
    final image = await writeTestImage();
    addTearDown(() => image.parent.delete(recursive: true));
    final harness = await FaceWorkerHarness.start(
      detectorFactory: FakeDetector.returning([degenerateFace(), faceAt(0)]),
      recognizerFactory: FakeRecognizer.returning(),
    );
    addTearDown(harness.close);
    await _initialize(harness);

    final responses = await _scan(harness, [image.path]);

    final item = responses.whereType<WorkerScanItem>().single;
    final result = responses.whereType<WorkerScanResult>().single;
    expect(item.errorCode, isNull);
    expect(item.faces, hasLength(1));
    expect(result.successes, 1);
    expect(result.failures, 0);
  });

  test('Given a face that cannot be embedded Then the scan skips it', () async {
    final image = await writeTestImage();
    addTearDown(() => image.parent.delete(recursive: true));
    final harness = await FaceWorkerHarness.start(
      detectorFactory: FakeDetector.returning([faceAt(0), faceAt(200)]),
      recognizerFactory: FakeRecognizer.returning(failFirst: true),
    );
    addTearDown(harness.close);
    await _initialize(harness);

    final responses = await _scan(harness, [image.path]);

    final item = responses.whereType<WorkerScanItem>().single;
    final result = responses.whereType<WorkerScanResult>().single;
    expect(item.errorCode, isNull);
    expect(item.faces, hasLength(1));
    expect(result.successes, 1);
    expect(result.failures, 0);
  });

  test('Given a mix of readable and unreadable files Then the counters reflect both', () async {
    final temp = await Directory.systemTemp.createTemp('phloreto_scan_mixed_');
    addTearDown(() => temp.delete(recursive: true));
    final missing = '${temp.path}/missing.jpg';
    final image = await writeTestImage();
    addTearDown(() => image.parent.delete(recursive: true));
    final harness = await FaceWorkerHarness.start(
      detectorFactory: FakeDetector.returning(const []),
      recognizerFactory: FakeRecognizer.returning(),
    );
    addTearDown(harness.close);
    await _initialize(harness);

    final responses = await _scan(harness, [missing, image.path]);

    final items = responses.whereType<WorkerScanItem>().toList();
    final result = responses.whereType<WorkerScanResult>().single;
    expect(items, hasLength(2));
    expect(items[0].errorCode, FaceProcessingErrorCode.imageDecode);
    expect(items[1].errorCode, isNull);
    expect(result.successes, 1);
    expect(result.failures, 1);
  });
}
