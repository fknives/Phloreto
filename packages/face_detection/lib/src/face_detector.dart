import 'face_model_source.dart';
import 'isolate/face_detector.dart';
import 'scan_result.dart';

/// Thresholds used by the YuNet detector.
class FaceDetectorOptions {
  const FaceDetectorOptions({required this.minScore, required this.nmsThreshold});

  /// Minimum YuNet confidence. Lower-confidence detections are dropped before embedding.
  final double minScore;

  /// NMS IoU threshold. Higher values keep more overlapping detections; lower values suppress more aggressively.
  final double nmsThreshold;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FaceDetectorOptions &&
          runtimeType == other.runtimeType &&
          minScore == other.minScore &&
          nmsThreshold == other.nmsThreshold;

  @override
  int get hashCode => Object.hash(minScore, nmsThreshold);

  @override
  String toString() => 'FaceDetectorOptions(minScore: $minScore, nmsThreshold: $nmsThreshold)';
}

typedef FaceModelProvider = Future<FaceModel> Function();

/// Runs detection and embedding in a long-lived worker isolate.
abstract class FaceDetector {
  /// Creates a detector that loads its models lazily on the first scan.
  factory FaceDetector({
    required FaceDetectorOptions options,
    FaceModelProvider modelProvider = FaceModel.loadDefaultModels,
    Duration sendPortTimeout = const Duration(seconds: 10),
    Duration readyTimeout = const Duration(seconds: 69),
    Duration shutdownTimeout = const Duration(seconds: 5),
  }) => FaceDetectorWorker(
    options: options,
    modelProvider: modelProvider,
    sendPortTimeout: sendPortTimeout,
    readyTimeout: readyTimeout,
    shutdownTimeout: shutdownTimeout,
  );

  ScanResult processFiles(List<String> paths);

  Future<void> cancelScan(int requestId);

  Future<void> dispose();
}
