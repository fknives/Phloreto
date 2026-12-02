import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_face_detection/face_detection.dart';

const _options = FaceDetectorOptions(minScore: 0.7, nmsThreshold: 0.4);

void main() {
  test('rejects new scans after dispose', () async {
    final detector = FaceDetector(options: _options, modelProvider: () async => throw StateError('not used'));

    await detector.dispose();

    expect(
      () => detector.processFiles(const []),
      throwsA(isA<FaceProcessingException>().having((error) => error.code, 'code', FaceProcessingErrorCode.disposed)),
    );
  });

  test('cancelling after dispose is a no-op', () async {
    final detector = FaceDetector(options: _options, modelProvider: () async => throw StateError('not used'));

    await detector.dispose();

    await expectLater(detector.cancelScan(42), completes);
  });

  test('surfaces model loading failures as a typed ScanFailed', () async {
    final detector = FaceDetector(options: _options, modelProvider: () async => throw StateError('model missing'));
    addTearDown(detector.dispose);

    final events = await detector.processFiles(const []).events.toList();

    final failed = events.whereType<ScanFailed>().single;
    expect(
      failed.error,
      isA<FaceProcessingException>().having((error) => error.code, 'code', FaceProcessingErrorCode.modelLoad),
    );
    expect(failed.error.message, contains('model missing'));
    expect(failed.trace, isNotNull);
  });
}
