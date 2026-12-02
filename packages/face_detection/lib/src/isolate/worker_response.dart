import '../detected_face.dart';
import '../failures.dart';

sealed class WorkerResponse {
  factory WorkerResponse.ready() => WorkerReady();

  factory WorkerResponse.stopped() => WorkerStopped();

  factory WorkerResponse.error(FaceProcessingException error, {int? requestId, StackTrace? trace}) =>
      WorkerError(error.code, error.message, trace?.toString(), requestId);

  factory WorkerResponse.scanStarted(int requestId, {required int total}) => WorkerScanStarted(requestId, total);
}

class WorkerReady implements WorkerResponse {
  const WorkerReady();
}

class WorkerStopped implements WorkerResponse {
  const WorkerStopped();
}

class WorkerError implements WorkerResponse {
  const WorkerError(this.code, this.message, this.stackTrace, this.requestId);

  final FaceProcessingErrorCode code;
  final String message;
  final String? stackTrace;
  final int? requestId;
}

class WorkerScanStarted implements WorkerResponse {
  const WorkerScanStarted(this.requestId, this.totalFiles);

  final int requestId;
  final int totalFiles;
}

class WorkerScanDecoded implements WorkerResponse {
  const WorkerScanDecoded({
    required this.requestId,
    required this.path,
    required this.imageWidth,
    required this.imageHeight,
  });

  final int requestId;
  final String path;
  final double imageWidth;
  final double imageHeight;
}

class WorkerScanItem implements WorkerResponse {
  factory WorkerScanItem.success({
    required int requestId,
    required int success,
    required int total,
    required String path,
    required int index,
    required List<DetectedFace> faces,
    required double imageWidth,
    required double imageHeight,
  }) => WorkerScanItem._(
    requestId: requestId,
    success: success,
    total: total,
    path: path,
    index: index,
    faces: faces,
    imageWidth: imageWidth,
    imageHeight: imageHeight,
    errorCode: null,
    error: null,
    trace: null,
  );

  factory WorkerScanItem.error({
    required int requestId,
    required int success,
    required int total,
    required String path,
    required int index,
    required FaceProcessingException error,
    required StackTrace? trace,
  }) => WorkerScanItem._(
    requestId: requestId,
    success: success,
    total: total,
    path: path,
    index: index,
    faces: [],
    imageWidth: 0,
    imageHeight: 0,
    errorCode: error.code,
    error: error.message,
    trace: trace?.toString(),
  );

  WorkerScanItem._({
    required this.requestId,
    required this.success,
    required this.total,
    required this.path,
    required this.index,
    required this.faces,
    required this.imageWidth,
    required this.imageHeight,
    required this.errorCode,
    required this.error,
    required this.trace,
  });

  final int requestId;
  final int success;
  final int total;
  final String path;
  final int index;
  final List<DetectedFace> faces;
  final double imageWidth;
  final double imageHeight;

  final FaceProcessingErrorCode? errorCode;
  final String? error;
  final String? trace;
}

class WorkerScanResult implements WorkerResponse {
  const WorkerScanResult({
    required this.requestId,
    required this.totalFiles,
    required this.successes,
    required this.failures,
    required this.cancelled,
  });

  final int requestId;
  final int totalFiles;
  final int successes;
  final int failures;
  final bool cancelled;
}
