import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_face_detection/face_detection.dart';
import 'package:phloreto_face_detection/src/isolate/worker_response.dart';

import 'face_worker_harness.dart';
import 'fakes/support.dart';

void main() {
  test('Given valid model factories Then init reports ready', () async {
    final harness = await FaceWorkerHarness.start(
      detectorFactory: FakeDetector.returning(const []),
      recognizerFactory: FakeRecognizer.returning(),
    );
    addTearDown(harness.close);

    harness.send(initCommand());

    expect(await harness.next(), isA<WorkerReady>());
  });

  test('Given custom thresholds Then they are passed to the detector factory', () async {
    var receivedMinScore = 0.0;
    var receivedNmsThreshold = 0.0;
    final harness = await FaceWorkerHarness.start(
      detectorFactory: (modelBytes, {required scoreThreshold, required nmsThreshold}) {
        receivedMinScore = scoreThreshold;
        receivedNmsThreshold = nmsThreshold;
        return FakeDetector(const []);
      },
      recognizerFactory: FakeRecognizer.returning(),
    );
    addTearDown(harness.close);

    harness.send(initCommand(minScore: 0.5, nmsThreshold: 0.9));
    await harness.next();

    expect(receivedMinScore, 0.5);
    expect(receivedNmsThreshold, 0.9);
  });

  test('Given recognizer init failure Then init reports modelLoad and releases the detector', () async {
    final events = <String>[];
    final harness = await FaceWorkerHarness.start(
      detectorFactory: FakeDetector.returning(const [], onDispose: () => events.add('detector')),
      recognizerFactory: (modelBytes) => throw StateError('recognizer init failed'),
    );
    addTearDown(harness.close);

    harness.send(initCommand());

    final response = await harness.next();
    expect(response, isA<WorkerError>());
    final error = response as WorkerError;
    expect(error.code, FaceProcessingErrorCode.modelLoad);
    expect(events, ['detector']);
  });

  test('Given detector init failure Then init reports modelLoad and skips the recognizer', () async {
    var recognizerCreated = false;
    final harness = await FaceWorkerHarness.start(
      detectorFactory: (modelBytes, {required scoreThreshold, required nmsThreshold}) =>
          throw StateError('detector init failed'),
      recognizerFactory: (modelBytes) {
        recognizerCreated = true;
        return FakeRecognizer();
      },
    );
    addTearDown(harness.close);

    harness.send(initCommand());

    final response = await harness.next();
    expect(response, isA<WorkerError>());

    final error = response as WorkerError;
    expect(error.code, FaceProcessingErrorCode.modelLoad);
    expect(error.message, contains('detector init failed'));
    expect(recognizerCreated, isFalse);
  });

  test('Given a typed detector init failure Then its code and message are preserved', () async {
    final harness = await FaceWorkerHarness.start(
      detectorFactory: (modelBytes, {required scoreThreshold, required nmsThreshold}) =>
          throw const FaceProcessingException('bad detector model', code: FaceProcessingErrorCode.unexpected),
      recognizerFactory: FakeRecognizer.returning(),
    );
    addTearDown(harness.close);

    harness.send(initCommand());

    final response = await harness.next();
    expect(response, isA<WorkerError>());

    final error = response as WorkerError;
    expect(error.code, FaceProcessingErrorCode.unexpected);
    expect(error.message, 'bad detector model');
  });
}
