import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_face_detection/src/isolate/worker_commands.dart';
import 'package:phloreto_face_detection/src/isolate/worker_response.dart';

import 'face_worker_harness.dart';
import 'fakes/support.dart';

Future<void> _initialize(FaceWorkerHarness harness) async {
  harness.send(initCommand());
  expect(await harness.next(), isA<WorkerReady>());
}

void main() {
  test('Given initialized models Then shutdown disposes the recognizer before the detector', () async {
    final events = <String>[];
    final harness = await FaceWorkerHarness.start(
      detectorFactory: FakeDetector.returning(const [], onDispose: () => events.add('detector')),
      recognizerFactory: FakeRecognizer.returning(onDispose: () => events.add('recognizer')),
    );
    addTearDown(harness.close);
    await _initialize(harness);

    harness.send(WorkerCommand.shutdown());

    expect(await harness.next(), isA<WorkerStopped>());
    expect(events, ['recognizer', 'detector']);
  });

  test('Given a running scan Then shutdown stops it and releases the models', () async {
    final image = await writeTestImage();
    addTearDown(() => image.parent.delete(recursive: true));
    final events = <String>[];
    final harness = await FaceWorkerHarness.start(
      detectorFactory: FakeDetector.returning([faceAt(0)], onDispose: () => events.add('detector')),
      recognizerFactory: FakeRecognizer.returning(onDispose: () => events.add('recognizer')),
    );
    addTearDown(harness.close);
    await _initialize(harness);

    final paths = List.filled(10, image.path);
    harness.send(WorkerCommand.scan(requestId: 1, paths: paths));
    expect(await harness.next(), isA<WorkerScanStarted>());

    while (true) {
      final response = await harness.next();
      if (response is WorkerScanItem) break;
    }

    harness.send(WorkerCommand.shutdown());

    WorkerScanResult? result;
    while (true) {
      final response = await harness.next();
      if (response is WorkerScanResult) result = response;
      if (response is WorkerStopped) break;
    }

    expect(result, isNotNull);
    expect(result!.cancelled, isTrue);
    expect(events, ['recognizer', 'detector']);
  });
}
