import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_face_detection/face_detection.dart';
import 'package:phloreto_face_detection/src/isolate/worker_response.dart';

void main() {
  test('WorkerResponse.error carries the public failure', () {
    final error = FaceProcessingException('failure', code: FaceProcessingErrorCode.imageDecode);

    final response = WorkerResponse.error(error, requestId: 7, trace: StackTrace.current);

    expect(response, isA<WorkerError>());
    final workerError = response as WorkerError;
    expect(workerError.code, FaceProcessingErrorCode.imageDecode);
    expect(workerError.message, 'failure');
    expect(workerError.requestId, 7);
    expect(workerError.stackTrace, isNotNull);
  });
}
