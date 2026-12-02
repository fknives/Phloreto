import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:phloreto_face_detection/src/isolate/worker_commands.dart';
import 'package:phloreto_face_detection/src/isolate/worker_response.dart';
import 'package:phloreto_face_detection/src/model_constants.dart';
import 'package:phloreto_face_detection/src/recognizer/face_recognizer.dart';

import 'face_worker_harness.dart';
import 'fakes/support.dart';

Future<void> _initialize(FaceWorkerHarness harness) async {
  harness.send(initCommand());
  expect(await harness.next(), isA<WorkerReady>());
}

void main() {
  test('Given a running scan Then cancel stops it between files', () async {
    final image = await writeTestImage();
    addTearDown(() => image.parent.delete(recursive: true));
    final harness = await FaceWorkerHarness.start(
      detectorFactory: FakeDetector.returning([faceAt(0)]),
      recognizerFactory: FakeRecognizer.returning(),
    );
    addTearDown(harness.close);
    await _initialize(harness);

    final paths = List.filled(10, image.path);
    harness.send(WorkerCommand.scan(requestId: 7, paths: paths));
    expect(await harness.next(), isA<WorkerScanStarted>());

    var itemCount = 0;
    while (true) {
      final response = await harness.next();
      if (response is WorkerScanItem) {
        itemCount++;
        break;
      }
    }

    harness.send(WorkerCommand.cancel(7));

    WorkerScanResult? result;
    while (true) {
      final response = await harness.next();
      if (response is WorkerScanItem) itemCount++;
      if (response is WorkerScanResult) {
        result = response;
        break;
      }
    }

    expect(result, isNotNull);
    expect(result.cancelled, isTrue);
    expect(result.successes, itemCount);
    expect(result.successes, lessThan(paths.length));
  });

  test('Given cancel during face recognition Then the remaining faces are skipped', () async {
    final image = await writeTestImage();
    addTearDown(() => image.parent.delete(recursive: true));
    final recognizer = _GatedRecognizer();
    final harness = await FaceWorkerHarness.start(
      detectorFactory: FakeDetector.returning([faceAt(0), faceAt(200)]),
      recognizerFactory: (modelBytes) => recognizer,
    );
    addTearDown(harness.close);
    await _initialize(harness);

    harness.send(WorkerCommand.scan(requestId: 3, paths: [image.path]));
    await recognizer.firstRecognized;

    harness.send(WorkerCommand.cancel(3));
    await Future<void>.delayed(Duration.zero);
    recognizer.releaseFirst.complete();

    WorkerScanResult? result;
    while (true) {
      final response = await harness.next();
      if (response is WorkerScanResult) {
        result = response;
        break;
      }
    }

    expect(result, isNotNull);
    expect(result.cancelled, isTrue);
    expect(result.successes, 0);
    expect(recognizer.calls, 1);
  });

  test('Given an unknown request id Then cancel is a no-op', () async {
    final image = await writeTestImage();
    addTearDown(() => image.parent.delete(recursive: true));
    final harness = await FaceWorkerHarness.start(
      detectorFactory: FakeDetector.returning(const []),
      recognizerFactory: FakeRecognizer.returning(),
    );
    addTearDown(harness.close);
    await _initialize(harness);

    harness.send(WorkerCommand.scan(requestId: 1, paths: List.filled(10, image.path)));
    expect(await harness.next(), isA<WorkerScanStarted>());
    harness.send(WorkerCommand.cancel(999));

    WorkerScanResult? result;
    while (true) {
      final response = await harness.next();
      if (response is WorkerScanResult) {
        result = response;
        break;
      }
    }

    expect(result, isNotNull);
    expect(result.cancelled, isFalse);
    expect(result.successes, 10);
    expect(result.failures, 0);
  });
}

class _GatedRecognizer implements FaceRecognizer {
  Future<void> get firstRecognized => _firstRecognized.future;
  final _firstRecognized = Completer<void>();
  final releaseFirst = Completer<void>();
  var calls = 0;

  @override
  Future<Float32List> recognize(img.Image image) async {
    calls++;
    if (calls == 1) {
      _firstRecognized.complete();
      await releaseFirst.future;
    }

    return Float32List(sfaceEmbeddingSize)..[0] = 1;
  }

  @override
  Future<void> dispose() async {}
}
