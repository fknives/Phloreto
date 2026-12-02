import 'dart:async';
import 'dart:isolate';

import 'package:flutter/foundation.dart';

import '../face_detector.dart';
import '../face_model_source.dart';
import '../failures.dart';
import '../scan_result.dart';
import './worker_commands.dart';
import 'face_detection_background.dart';
import 'worker_response.dart';

class FaceDetectorWorker implements FaceDetector {
  FaceDetectorWorker({
    required this.options,
    required this.modelProvider,
    required this.sendPortTimeout,
    required this.readyTimeout,
    required this.shutdownTimeout,
  });

  final FaceDetectorOptions options;
  final FaceModelProvider modelProvider;
  final Duration sendPortTimeout;
  final Duration readyTimeout;
  final Duration shutdownTimeout;
  bool _disposed = false;
  int _nextRequestId = 0;
  final Map<int, StreamController<ScanEvent>> _scans = {};
  Future<SendPort>? _runningInit;
  Completer<void>? _workerShutdownResponse;
  Future<void> Function()? _releaseResources;

  @override
  ScanResult processFiles(List<String> paths) {
    if (_disposed) {
      throw const FaceProcessingException(
        'The face detector has been disposed.',
        code: FaceProcessingErrorCode.disposed,
      );
    }

    final requestId = _nextRequestId++;
    final controller = StreamController<ScanEvent>();
    _scans[requestId] = controller;
    controller.onCancel = () {
      if (_scans.remove(requestId) == null) return;
      unawaited(
        _awaitRunningIsolate().then(
          (commands) => commands.send(WorkerCommand.cancel(requestId)),
          onError: (Object error, StackTrace trace) {},
        ),
      );
    };
    controller.onListen = () {
      _awaitRunningIsolate()
          .then(
            (commands) => commands.send(WorkerCommand.scan(requestId: requestId, paths: paths)),
            onError: (Object error, StackTrace trace) {
              final controller = _scans.remove(requestId);
              if (controller == null || controller.isClosed) return;
              controller.add(
                ScanFailed(
                  error: _asProcessingException(
                    error,
                    code: FaceProcessingErrorCode.unexpected,
                    fallback: 'Could not start the face worker: $error',
                  ),
                  trace: trace,
                ),
              );
              controller.close().ignore();
            },
          )
          .ignore();
    };

    return ScanResult(id: requestId, events: controller.stream);
  }

  @override
  Future<void> cancelScan(int requestId) async {
    if (_disposed) return;
    return _awaitRunningIsolate().then((commands) => commands.send(CancelScan(requestId))).onErrorNull();
  }

  Future<SendPort> _awaitRunningIsolate() {
    final running = _runningInit ?? _createIsolate();
    _runningInit = running;
    return running;
  }

  Future<SendPort> _createIsolate() async {
    final FaceModel model;
    try {
      model = await _getModelOrThrow();
    } catch (error) {
      _runningInit = null;
      rethrow;
    }

    final exitPort = ReceivePort();
    final sendPort = Completer<SendPort>();
    final ready = Completer();
    final messages = ReceivePort();

    final subscription = messages.listen((message) {
      if (message is SendPort && !sendPort.isCompleted) {
        sendPort.complete(message);
        return;
      }
      if (message is WorkerReady && !ready.isCompleted) {
        ready.complete();
        return;
      }
      if (message is WorkerError && !ready.isCompleted) {
        final (error, stackTrace) = _convertWorkerError(message);
        ready.completeError(error, stackTrace);
        return;
      }
      if (message is WorkerResponse) {
        _handleMessage(message);
        return;
      }
      debugPrint("Unrecognized response received: $message");
    });
    final exitSubscription = exitPort.listen((_) {
      exitPort.close();
      dispose();
    });
    try {
      final isolate = await Isolate.spawn(
        faceWorkerEntry,
        messages.sendPort,
        debugName: 'phloreto-facedetection-worker',
        onExit: exitPort.sendPort,
        errorsAreFatal: true,
      );

      _releaseResources = () async {
        isolate.kill(priority: Isolate.immediate);
        Future.wait([subscription.cancel(), exitSubscription.cancel()]);
      };

      final commands = await sendPort.future.timeout(sendPortTimeout);
      commands.send(_initCommand(model));
      await ready.future.timeout(readyTimeout);
      return commands;
    } catch (error, trace) {
      _runningInit = null;
      await _releaseResources?.call();
      _releaseResources = null;
      Error.throwWithStackTrace(
        _asProcessingException(
          error,
          fallback: 'Could not start the face worker: $error',
          code: FaceProcessingErrorCode.modelLoad,
        ),
        trace,
      );
    }
  }

  Future<FaceModel> _getModelOrThrow() async {
    try {
      return await modelProvider();
    } catch (error, trace) {
      Error.throwWithStackTrace(
        _asProcessingException(
          error,
          code: FaceProcessingErrorCode.modelLoad,
          fallback: 'Could not load the face models: $error',
        ),
        trace,
      );
    }
  }

  (FaceProcessingException, StackTrace) _convertWorkerError(WorkerError message) {
    final error = FaceProcessingException(message.message, code: message.code);
    final stackTrace = message.stackTrace?.isNotEmpty != true
        ? StackTrace.current
        : StackTrace.fromString(message.stackTrace ?? "");
    return (error, stackTrace);
  }

  WorkerCommand _initCommand(FaceModel model) => WorkerCommand.init(
    detectionModel: model.detector,
    recognitionModel: model.recognizer,
    minScore: options.minScore,
    nmsThreshold: options.nmsThreshold,
  );

  @override
  Future<void> dispose() async {
    _disposed = true;
    final commands = await _runningInit?.onErrorNull();
    if (commands != null) {
      final stopped = Completer<void>();
      _workerShutdownResponse = stopped;
      commands.send(WorkerCommand.shutdown());
      try {
        await stopped.future.timeout(shutdownTimeout);
      } on TimeoutException {
        // we won't wait any longer
      }
    }

    for (final controller in _scans.values) {
      if (controller.isClosed) continue;
      controller.addError(
        const FaceProcessingException('The face detector has been disposed.', code: FaceProcessingErrorCode.disposed),
      );
      unawaited(controller.close());
    }
    await _releaseResources?.call();
    _scans.clear();
  }

  void _handleMessage(WorkerResponse message) {
    switch (message) {
      case WorkerReady():
        // Handled during initialization
        return;
      case WorkerStopped():
        if (_workerShutdownResponse?.isCompleted == false) {
          _workerShutdownResponse?.complete();
        }
        return;
      case WorkerScanResult():
        final result = (message.cancelled)
            ? ScanCancelled(totalFiles: message.totalFiles, failures: message.failures, successes: message.successes)
            : ScanFinished(totalFiles: message.totalFiles, failures: message.failures, successes: message.successes);
        final stream = _scans.remove(message.requestId);
        stream?.add(result);
        stream?.close();
        return;
      case WorkerError():
        final requestId = message.requestId;
        if (requestId == null) {
          // Handled during initialization
          return;
        }
        final stream = _scans.remove(message.requestId);
        stream?.add(
          ScanFailed(
            error: FaceProcessingException(message.message, code: message.code),
            trace: message.stackTrace == null ? null : StackTrace.fromString(message.stackTrace ?? ""),
          ),
        );
        stream?.close();
        return;
      case WorkerScanStarted():
        _scans[message.requestId]?.add(ScanStarted(totalFiles: message.totalFiles));
        return;
      case WorkerScanDecoded():
        _scans[message.requestId]?.add(
          ItemDecoded(path: message.path, imageWidth: message.imageWidth, imageHeight: message.imageHeight),
        );
        return;
      case WorkerScanItem():
        _scans[message.requestId]?.add(
          ItemScanned(
            imageHeight: message.imageHeight,
            imageWidth: message.imageWidth,
            faces: message.faces,
            index: message.index,
            total: message.total,
            path: message.path,
            error: message.errorCode == null
                ? null
                : FaceProcessingException(
                    message.error ?? 'Unknown face processing failure.',
                    code: message.errorCode!,
                  ),
            trace: message.trace == null ? null : StackTrace.fromString(message.trace ?? ""),
          ),
        );
        return;
    }
  }
}

FaceProcessingException _asProcessingException(
  Object error, {
  required FaceProcessingErrorCode code,
  required String fallback,
}) {
  if (error is FaceProcessingException) return error;
  return FaceProcessingException(fallback, code: code, cause: error);
}

extension AsNullable<T> on Future<T> {
  Future<T?> onErrorNull() => then<T?>((it) => it).catchError((_) => null);
}
