import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart';

import '../detected_face.dart';
import '../detector/yunet_detected_face.dart';
import '../detector/yunet_detector.dart';
import '../failures.dart';
import '../recognizer/align_face.dart';
import '../recognizer/face_not_embeddable_error.dart';
import '../recognizer/face_recognizer.dart';
import '../util/ort_env_helper.dart';
import 'worker_commands.dart';
import 'worker_response.dart';

/// Adapts the isolate message to [faceWorkerMain]'s optional arguments.
void faceWorkerEntry(SendPort mainSendPort) {
  faceWorkerMain(mainSendPort);
}

typedef DetectorFactory =
    YunetDetector Function(Uint8List modelBytes, {required double scoreThreshold, required double nmsThreshold});

typedef RecognizerFactory = FaceRecognizer Function(Uint8List modelBytes);

/// Entry point for the persistent worker isolate.
void faceWorkerMain(
  SendPort mainSendPort, {
  DetectorFactory detectorFactory = YunetDetector.init,
  RecognizerFactory recognizerFactory = FaceRecognizer.init,
}) {
  final receivePort = ReceivePort();
  final processor = _EventProcessor(
    detectorFactory: detectorFactory,
    mainSendPort: mainSendPort,
    recognizerFactory: recognizerFactory,
    onClose: receivePort.close,
  );
  receivePort.listen((message) async {
    if (message is! WorkerCommand) {
      debugPrint("Unrecognized command received: $message");
      return;
    }
    switch (message) {
      case WorkerInit():
        await processor._init(message);
        return;
      case WorkerShutdown():
        await processor._shutdown(message);
        return;
      case StartScan():
        processor._startScan(message);
        return;
      case CancelScan():
        processor._cancelScan(message);
        return;
    }
  });

  mainSendPort.send(receivePort.sendPort);
}

class _EventProcessor {
  _EventProcessor({
    required this.detectorFactory,
    required this.recognizerFactory,
    required this.mainSendPort,
    required this.onClose,
  });

  final void Function() onClose;
  final SendPort mainSendPort;
  final DetectorFactory detectorFactory;
  final RecognizerFactory recognizerFactory;

  YunetDetector? _detector;
  FaceRecognizer? _faceRecognizer;
  _ProcessJob? _runningScan;
  final _contextsById = <int, _ProcessContext>{};

  Future<void> _init(WorkerInit message) async {
    try {
      _detector = detectorFactory(
        message.detectionModel,
        scoreThreshold: message.minScore,
        nmsThreshold: message.nmsThreshold,
      );
      _faceRecognizer = recognizerFactory(message.recognitionModel);
      debugPrint('[face] initialized (minScore=${message.minScore}, nmsThreshold=${message.nmsThreshold})');
      mainSendPort.send(WorkerResponse.ready());
    } catch (error, stackTrace) {
      final failedDetector = _detector;
      final failedRecognizer = _faceRecognizer;
      _detector = null;
      _faceRecognizer = null;
      // Release whatever was created before the failure.
      await _releaseFaceModels(recognizer: failedRecognizer, detector: failedDetector);
      mainSendPort.send(
        WorkerResponse.error(
          error is FaceProcessingException
              ? error
              : FaceProcessingException(
                  'Could not initialize the face models: $error',
                  code: FaceProcessingErrorCode.modelLoad,
                  cause: error,
                ),
          trace: stackTrace,
        ),
      );
    }
  }

  Future<void> _shutdown(WorkerShutdown message) async {
    try {
      for (final ctx in _contextsById.values) {
        ctx.isCancelled = true;
      }
      await _runningScan?.action;
      final stoppedDetector = _detector;
      final stoppedRecognizer = _faceRecognizer;
      _detector = null;
      _faceRecognizer = null;
      await _releaseFaceModels(recognizer: stoppedRecognizer, detector: stoppedDetector);
    } finally {
      mainSendPort.send(WorkerResponse.stopped());
      onClose();
    }
  }

  void _startScan(StartScan message) {
    final currentDetector = _detector;
    final currentFaceRecognizer = _faceRecognizer;
    if (currentDetector == null || currentFaceRecognizer == null) {
      mainSendPort.send(
        WorkerResponse.error(
          const FaceProcessingException('Face worker is not initialized.', code: FaceProcessingErrorCode.detection),
          requestId: message.requestId,
        ),
      );
      return;
    }

    final ctx = _ProcessContext(message);
    _contextsById[message.requestId] = ctx;
    final job = _ProcessJob(
      ctx,
      action: (_runningScan?.action ?? Future.value(null)).then(
        (_) => _processFiles(mainSendPort, currentDetector, currentFaceRecognizer, ctx)
            .catchError((Object error, StackTrace trace) {
              mainSendPort.send(
                WorkerResponse.error(
                  _asProcessingException(
                    error,
                    code: FaceProcessingErrorCode.unexpected,
                    fallback: 'Could not scan the selected files: $error',
                  ),
                  trace: trace,
                  requestId: message.requestId,
                ),
              );
            })
            .whenComplete(() {
              _contextsById.remove(ctx.request.requestId);
              if (_runningScan?.ctx == ctx) {
                _runningScan = null;
              }
            }),
      ),
    );
    _runningScan = job;
  }

  void _cancelScan(CancelScan message) {
    _contextsById[message.requestId]?.isCancelled = true;
  }
}

class _ProcessJob {
  _ProcessJob(this.ctx, {required this.action});

  Future<void> action;
  final _ProcessContext ctx;
}

class _ProcessContext {
  _ProcessContext(this.request);

  bool isCancelled = false;
  final StartScan request;
}

Future<void> _processFiles(
  SendPort sendPort,
  YunetDetector detector,
  FaceRecognizer faceRecognizer,
  _ProcessContext ctx,
) async {
  final total = ctx.request.paths.length;
  sendPort.send(WorkerResponse.scanStarted(ctx.request.requestId, total: total));

  var success = 0;
  var failures = 0;

  for (final path in ctx.request.paths) {
    final index = failures + success;
    if (ctx.isCancelled) {
      break;
    }
    try {
      if (ctx.isCancelled) break;
      final Uint8List bytes = await _loadImageFile(path);
      final Image decoded = await _decodeImageBytes(bytes, path: path);
      final Image oriented = await _orientImage(decoded, path: path);
      if (ctx.isCancelled) break;
      sendPort.send(
        WorkerScanDecoded(
          requestId: ctx.request.requestId,
          path: path,
          imageWidth: oriented.width.toDouble(),
          imageHeight: oriented.height.toDouble(),
        ),
      );

      final detection = await detector.detect(oriented);
      final detectedFaces = await _runFaceRecognition(
        faceRecognizer,
        detection,
        oriented,
        path: path,
        isCancelled: () => ctx.isCancelled,
      );
      if (ctx.isCancelled) break;

      success++;
      sendPort.send(
        WorkerScanItem.success(
          requestId: ctx.request.requestId,
          success: success,
          total: total,
          path: path,
          faces: detectedFaces,
          imageHeight: detection.imageSize.height,
          imageWidth: detection.imageSize.width,
          index: index,
        ),
      );
    } catch (error, trace) {
      failures++;
      sendPort.send(
        WorkerScanItem.error(
          requestId: ctx.request.requestId,
          success: success,
          total: total,
          path: path,
          index: index,
          error: _asProcessingException(
            error,
            code: FaceProcessingErrorCode.unexpected,
            fallback: 'Could not process $path: $error',
          ),
          trace: trace,
        ),
      );
    }
  }

  sendPort.send(
    WorkerScanResult(
      requestId: ctx.request.requestId,
      totalFiles: total,
      successes: success,
      failures: failures,
      cancelled: ctx.isCancelled,
    ),
  );
}

Future<Uint8List> _loadImageFile(String path) async {
  try {
    return await File(path).readAsBytes();
  } on FileSystemException catch (error) {
    throw FaceProcessingException(
      'Could not read $path: ${error.message}',
      code: FaceProcessingErrorCode.imageDecode,
      cause: error,
    );
  }
}

Future<Image> _decodeImageBytes(Uint8List bytes, {required String path}) async {
  try {
    final decoded = decodeImage(bytes);
    if (decoded == null) {
      throw const FaceProcessingException(
        'Could not decode the image bytes.',
        code: FaceProcessingErrorCode.imageDecode,
      );
    }
    return decoded;
  } catch (error) {
    throw FaceProcessingException(
      'Could not decode $path: $error',
      code: FaceProcessingErrorCode.imageDecode,
      cause: error,
    );
  }
}

Future<Image> _orientImage(Image image, {required String path}) async {
  try {
    return bakeOrientation(image);
  } catch (error) {
    throw FaceProcessingException(
      'Could not orient image $path: $error',
      code: FaceProcessingErrorCode.imageDecode,
      cause: error,
    );
  }
}

Future<List<DetectedFace>> _runFaceRecognition(
  FaceRecognizer faceRecognizer,
  YunetDetectedFaceResult detection,
  Image oriented, {
  required bool Function() isCancelled,
  required String path,
}) async {
  final detectedFaces = <DetectedFace>[];
  for (final detectedFace in detection.faces) {
    if (isCancelled()) break;
    try {
      final aligned = alignFace(oriented, detectedFace);
      final embedding = await faceRecognizer.recognize(aligned);
      detectedFaces.add(DetectedFace(box: detectedFace.box, score: detectedFace.score, embedding: embedding));
    } on FaceNotEmbeddableException catch (error, trace) {
      debugPrint('[face] Skipping non-embeddable face in $path: ${error.message} [$trace]');
      continue;
    }
  }

  return detectedFaces;
}

FaceProcessingException _asProcessingException(
  Object error, {
  required FaceProcessingErrorCode code,
  required String fallback,
}) {
  if (error is FaceProcessingException) return error;
  return FaceProcessingException(fallback, code: code, cause: error);
}

/// Releases the worker's ONNX sessions and then the shared environment.
///
/// Sessions must be released before the environment, and both must be released before the isolate exits.
/// Each step is attempted even if an earlier one fails, so a single release error does not leak the others.
Future<void> _releaseFaceModels({FaceRecognizer? recognizer, YunetDetector? detector}) async {
  final recognizerReleased = await _releaseModel('recognizer', recognizer?.dispose);
  final detectorReleased = await _releaseModel('detector', detector?.dispose);

  // The environment is initialized by whichever model factory ran first, so neither model owns it.
  // Release it only once both sessions are gone.
  if (recognizerReleased && detectorReleased) OrtEnvHelper.release();
}

Future<bool> _releaseModel(String name, Future<void> Function()? dispose) async {
  if (dispose == null) return true;
  try {
    await dispose();
    return true;
  } catch (error, stackTrace) {
    debugPrint('[face] Could not release the $name: $error\n$stackTrace');
    return false;
  }
}
