import 'dart:async';

import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_face_detection/face_detection.dart';
import 'package:phloreto_storage/phloreto_storage.dart';

import '../sources/library_session.dart';

/// Creates a face detector for the scan. Injected so tests can fake it.
typedef DetectorFactory = FaceDetector Function(FaceDetectorOptions options);

/// [ScanService] backed by the face detector and the library database.
class ScanServiceImpl implements ScanService {
  ScanServiceImpl(this._library, this._session, {DetectorFactory detectorFactory = _defaultDetector})
    : _detectorFactory = detectorFactory {
    _folderPath = _library.snapshot?.folderPath;
    _librarySubscription = _library.updates.listen(_onLibraryChanged);
  }

  final LibraryRepository _library;
  final LibrarySession _session;
  final DetectorFactory _detectorFactory;
  final StreamController<ScanProgress> _controller = StreamController<ScanProgress>.broadcast();
  late final StreamSubscription<LibrarySnapshot?> _librarySubscription;

  FaceDetector? _worker;
  FaceDetectorOptions? _workerOptions;
  ScanResult? _activeScan;
  String? _folderPath;

  /// Changes when a run starts or the library changes, so stale runs cannot report progress.
  int _runGeneration = 0;
  bool _running = false;
  bool _cancelled = false;
  bool _disposed = false;
  Completer<void>? _runFinished;

  @override
  Stream<ScanProgress> get updates => _controller.stream;

  @override
  Future<AppResult<void>> start() async {
    if (_disposed) {
      return const Err(ScanFailure(AppFailureReason.scanServiceClosed));
    }
    if (_running) {
      return const Err(ScanFailure(AppFailureReason.scanAlreadyRunning));
    }

    final LibrarySnapshot snapshot;
    switch (await _library.refresh()) {
      case Ok<LibrarySnapshot, AppFailure>() && final ok:
        snapshot = ok.value;
      case Err<LibrarySnapshot, AppFailure>() && final err:
        return Err<void, AppFailure>(err.failure);
    }
    final paths = snapshot.pendingScanPaths;

    final imagesByRelativePath = {for (final image in snapshot.images) image.relativePath: image};
    final pathsToScan = [
      for (final path in paths)
        if (imagesByRelativePath.containsKey(path)) path,
    ];
    final scannedPaths = paths.toSet();
    final untouched = snapshot.images.where((image) => !scannedPaths.contains(image.relativePath));
    final baseProcessed = untouched.where((image) => image.isProcessed).length;
    final baseFaces = untouched.fold<int>(0, (sum, image) => sum + image.faceCount);
    final total = snapshot.imageCount;
    final imagesByPath = {
      for (final path in pathsToScan) _absolutePath(snapshot.folderPath, path): imagesByRelativePath[path]!,
    };

    if (pathsToScan.isEmpty) {
      _emit(
        ScanProgress(
          phase: ScanPhase.completed,
          total: total,
          processed: snapshot.processedCount,
          faces: snapshot.images.fold<int>(0, (sum, image) => sum + image.faceCount),
        ),
      );
      return const Ok<void, AppFailure>(null);
    }

    try {
      final storage = await _session.storageFor(snapshot.folderPath);
      final worker = await _ensureWorker(_session.recognition);
      final scan = worker.processFiles([for (final path in pathsToScan) _absolutePath(snapshot.folderPath, path)]);
      final generation = ++_runGeneration;
      _activeScan = scan;
      _running = true;
      _cancelled = false;
      final finished = Completer<void>();
      _runFinished = finished;

      _emit(ScanProgress(phase: ScanPhase.running, total: total, processed: baseProcessed, faces: baseFaces));
      unawaited(
        _consume(
          generation: generation,
          scan: scan,
          storage: storage,
          imagesByPath: imagesByPath,
          baseProcessed: baseProcessed,
          baseFaces: baseFaces,
          total: total,
          expected: pathsToScan.length,
          finished: finished,
        ),
      );
      return const Ok<void, AppFailure>(null);
    } on FaceProcessingException catch (error, stackTrace) {
      return Err(ScanFailure(AppFailureReason.couldNotStartScan, cause: error, stackTrace: stackTrace));
    } catch (error, stackTrace) {
      return Err(ScanFailure(AppFailureReason.couldNotStartScan, cause: error, stackTrace: stackTrace));
    }
  }

  Future<void> _consume({
    required int generation,
    required ScanResult scan,
    required Storage storage,
    required Map<String, LibraryImage> imagesByPath,
    required int baseProcessed,
    required int baseFaces,
    required int total,
    required int expected,
    required Completer<void> finished,
  }) async {
    final clock = Stopwatch()..start();
    var failures = 0;
    var failed = false;
    var done = 0;
    var faceTotal = baseFaces;
    String? currentFile;

    try {
      await for (final event in scan.events) {
        if (generation != _runGeneration) return;

        switch (event) {
          case ScanStarted():
          case ItemDecoded():
          case ScanFinished():
            break;

          case ItemScanned():
            final image = imagesByPath[event.path];
            if (image == null) break; // stale event from another run

            done++;
            currentFile = image.name;
            final processed = (baseProcessed + done).clamp(0, total).toInt();

            if (event.error != null) {
              failures++;
              _emitForRun(
                generation,
                ScanProgress(
                  phase: ScanPhase.running,
                  total: total,
                  processed: processed,
                  failed: failures,
                  faces: faceTotal,
                  currentFile: currentFile,
                  elapsed: clock.elapsed,
                ),
              );
              break;
            }

            try {
              final stored = await storage.saveImageResult(
                relativePath: image.relativePath,
                width: event.imageWidth.round(),
                height: event.imageHeight.round(),
                sizeBytes: image.sizeBytes,
                mtimeMs: image.mtimeMs,
                detectedFaces: [
                  for (final face in event.faces)
                    NewFace.fromVector(
                      box: BoxOnImage(x1: face.box.left, y1: face.box.top, x2: face.box.right, y2: face.box.bottom),
                      score: face.score,
                      vector: face.embedding,
                    ),
                ],
              );
              faceTotal += stored.faceCount;
              _emitForRun(
                generation,
                ScanProgress(
                  phase: ScanPhase.running,
                  total: total,
                  processed: processed,
                  failed: failures,
                  faces: faceTotal,
                  currentFile: currentFile,
                  elapsed: clock.elapsed,
                ),
              );
            } catch (error) {
              failures++;
              _emitForRun(
                generation,
                ScanProgress(
                  phase: ScanPhase.running,
                  total: total,
                  processed: processed,
                  failed: failures,
                  faces: faceTotal,
                  currentFile: currentFile,
                  elapsed: clock.elapsed,
                ),
              );
            }

          case ScanCancelled():
            _cancelled = true;

          case ScanFailed():
            failed = true;
            clock.stop();
            _emitForRun(
              generation,
              ScanProgress(
                phase: ScanPhase.failed,
                total: total,
                processed: baseProcessed + done,
                failed: failures,
                faces: faceTotal,
                currentFile: currentFile,
                elapsed: clock.elapsed,
                error: AppFailureReason.scanStoppedUnexpectedly,
              ),
            );
        }
      }

      clock.stop();
      if (failed) return;
      if (generation != _runGeneration) return;

      final complete = !_cancelled && failures == 0 && done == expected;
      if (complete) {
        await storage.markScanComplete();
      }

      _emitForRun(
        generation,
        ScanProgress(
          phase: _cancelled ? ScanPhase.cancelled : ScanPhase.completed,
          total: total,
          processed: (baseProcessed + done).clamp(0, total).toInt(),
          failed: failures,
          faces: faceTotal,
          currentFile: currentFile,
          elapsed: clock.elapsed,
          warningFailures: complete || failures == 0 ? null : failures,
        ),
      );
    } catch (error) {
      clock.stop();
      _emitForRun(
        generation,
        ScanProgress(
          phase: ScanPhase.failed,
          total: total,
          processed: baseProcessed + done,
          failed: failures,
          faces: faceTotal,
          currentFile: currentFile,
          elapsed: clock.elapsed,
          error: AppFailureReason.scanStoppedUnexpectedly,
        ),
      );
    } finally {
      _running = false;
      _activeScan = null;
      // Re-plan once the run ends so the snapshot's pending list reflects what actually remains.
      // A run from a previous library must not refresh the newly opened one.
      if (generation == _runGeneration && _library.snapshot != null) {
        await _library.refresh();
      }
      if (!finished.isCompleted) finished.complete();
      if (identical(_runFinished, finished)) _runFinished = null;
    }
  }

  void _emit(ScanProgress progress) {
    if (!_controller.isClosed) _controller.add(progress);
  }

  void _emitForRun(int generation, ScanProgress progress) {
    if (generation == _runGeneration) _emit(progress);
  }

  void _onLibraryChanged(LibrarySnapshot? snapshot) {
    final folderPath = snapshot?.folderPath;
    if (folderPath == _folderPath) return;
    _folderPath = folderPath;
    _runGeneration++;
    if (_running) cancel().ignore();
    _emit(ScanProgress.idle);
  }

  Future<FaceDetector> _ensureWorker(RecognitionConfig config) async {
    final options = FaceDetectorOptions(minScore: config.minScore, nmsThreshold: config.nmsThreshold);
    final existing = _worker;
    if (existing != null && _workerOptions == options) return existing;

    if (existing != null) {
      await existing.dispose();
      _worker = null;
      _workerOptions = null;
    }

    final worker = _detectorFactory(options);
    _worker = worker;
    _workerOptions = options;
    return worker;
  }

  static FaceDetector _defaultDetector(FaceDetectorOptions options) => FaceDetector(options: options);

  @override
  Future<void> cancel() async {
    _cancelled = true;
    final scan = _activeScan;
    if (scan != null) {
      await _worker?.cancelScan(scan.id);
    }
  }

  @override
  Future<void> cancelAndWait() async {
    final finished = _runFinished;
    await cancel();
    if (finished != null) await finished.future;
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _librarySubscription.cancel();
    await cancel();
    await _worker?.dispose();
    _worker = null;
    _workerOptions = null;
    await _controller.close();
  }

  String _absolutePath(String folderPath, String relativePath) {
    if (folderPath.endsWith('/') || folderPath.endsWith(r'\')) return '$folderPath$relativePath';
    return '$folderPath/$relativePath';
  }
}
