import 'detected_face.dart';
import 'failures.dart';

class ScanResult {
  const ScanResult({required this.id, required this.events});

  final int id;
  final Stream<ScanEvent> events;
}

sealed class ScanEvent {
  const ScanEvent();
}

final class ScanStarted extends ScanEvent {
  const ScanStarted({required this.totalFiles});

  final int totalFiles;
}

final class ScanFailed extends ScanEvent {
  const ScanFailed({required this.error, this.trace});

  final FaceProcessingException error;
  final StackTrace? trace;
}

/// The image was decoded and its oriented dimensions are known, but face detection and embedding are still running.
final class ItemDecoded extends ScanEvent {
  const ItemDecoded({required this.path, required this.imageWidth, required this.imageHeight});

  final String path;
  final double imageWidth;
  final double imageHeight;
}

/// One image was processed.
final class ItemScanned extends ScanEvent {
  const ItemScanned({
    required this.index,
    required this.total,
    required this.path,
    required this.faces,
    required this.imageWidth,
    required this.imageHeight,
    this.error,
    this.trace,
  });

  final int index;
  final int total;
  final String path;
  final List<DetectedFace> faces;
  final FaceProcessingException? error;
  final StackTrace? trace;

  final double imageWidth;
  final double imageHeight;
}

final class ScanFinished extends ScanEvent {
  const ScanFinished({required this.totalFiles, required this.successes, required this.failures});

  final int totalFiles;
  final int successes;
  final int failures;
}

final class ScanCancelled extends ScanEvent {
  ScanCancelled({required this.totalFiles, required this.successes, required this.failures});

  final int totalFiles;
  final int successes;
  final int failures;
}
