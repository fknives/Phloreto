import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_face_detection/face_detection.dart';
import 'package:phloreto_face_detection/src/isolate/worker_response.dart';

void main() {
  test('WorkerScanItem.error carries the failure and no faces', () {
    final item = WorkerScanItem.error(
      requestId: 7,
      success: 1,
      total: 3,
      path: 'a.jpg',
      index: 1,
      error: FaceProcessingException('failed', code: FaceProcessingErrorCode.detection),
      trace: StackTrace.current,
    );

    expect(item.errorCode, FaceProcessingErrorCode.detection);
    expect(item.error, 'failed');
    expect(item.faces, isEmpty);
    expect(item.imageWidth, 0);
    expect(item.imageHeight, 0);
    expect(item.trace, isNotNull);
  });
}
