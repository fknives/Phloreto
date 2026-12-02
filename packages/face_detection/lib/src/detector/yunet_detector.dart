import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart';
import 'package:onnxruntime_v2/onnxruntime_v2.dart';

import '../failures.dart';
import '../util/ort_env_helper.dart';
import 'yunet_detected_face.dart';
import 'yunet_input.dart';
import 'yunet_output.dart';

/// Wrapper around the YuNet detector model, to detect where faces are on an image.
class YunetDetector {
  factory YunetDetector.init(Uint8List modelBytes, {double scoreThreshold = 0.5, double nmsThreshold = 0.4}) {
    OrtEnvHelper.init();
    final options = OrtSessionOptions();
    try {
      options.setSessionExecutionMode(OrtSessionExecutionMode.ortSequential);
      options.setSessionGraphOptimizationLevel(GraphOptimizationLevel.ortEnableAll);
      final session = OrtSession.fromBuffer(modelBytes, options);
      debugPrint(
        '[yunet] loaded model (${modelBytes.lengthInBytes} bytes), inputs: ${session.inputNames}, outputs: ${session.outputNames}',
      );

      return YunetDetector._(session, scoreThreshold: scoreThreshold, nmsThreshold: nmsThreshold);
    } finally {
      options.release();
    }
  }

  YunetDetector._(this._session, {required double scoreThreshold, required double nmsThreshold})
    : _scoreThreshold = scoreThreshold,
      _nmsThreshold = nmsThreshold;

  final OrtSession _session;
  final double _scoreThreshold;
  final double _nmsThreshold;
  bool _released = false;

  Future<void> dispose() async {
    if (_released) return;
    _released = true;
    await _session.release();
  }

  Future<YunetDetectedFaceResult> detect(Image image) async {
    if (_released) {
      throw const FaceProcessingException(
        'Detector has already been released.',
        code: FaceProcessingErrorCode.detection,
      );
    }
    final input = YunetInput.fromImage(image);
    final tensor = OrtValueTensor.createTensorWithDataList(input.modelInput, [1, 3, input.inputSize, input.inputSize]);

    final runOptions = OrtRunOptions();
    List<OrtValue?> outputs;
    try {
      outputs = _session.run(runOptions, {_session.inputNames.first: tensor});
    } finally {
      tensor.release();
      runOptions.release();
    }
    try {
      final output = YunetOutput.fromRaw(outputs, outputNames: _session.outputNames, inputSize: input.inputSize);

      return YunetDetectedFaceResult(
        faces: processOutput(
          output: output,
          input: input,
          scoreThreshold: _scoreThreshold,
          nmsThreshold: _nmsThreshold,
        ),
        imageSize: input.imageSize,
      );
    } finally {
      for (final output in outputs) {
        output?.release();
      }
    }
  }

  static List<YunetDetectedFace> processOutput({
    required YunetOutput output,
    required YunetInput input,
    required double scoreThreshold,
    required double nmsThreshold,
  }) {
    if (input.canvasToImageScale <= 0) {
      throw FaceProcessingException(
        'canvasToImageScale must be positive, got ${input.canvasToImageScale}.',
        code: FaceProcessingErrorCode.detection,
      );
    }

    final candidates = <YunetDetectedFace>[];
    for (final level in output.levels) {
      for (var predictionIndex = 0; predictionIndex < level.totalAnchors; predictionIndex++) {
        final score = level.scores[predictionIndex];
        if (score < scoreThreshold) continue;

        final cellX = predictionIndex % level.gridWidth;
        final cellY = predictionIndex ~/ level.gridWidth;
        final cellSize = input.inputSize ~/ level.gridWidth;
        double scaleToImage(num value) {
          return value * cellSize * input.canvasToImageScale;
        }

        final boxPrediction = level.bbox[predictionIndex];
        final box = Rect.fromCenter(
          center: Offset(scaleToImage(cellX + boxPrediction[0]), scaleToImage(cellY + boxPrediction[1])),
          width: scaleToImage(exp(boxPrediction[2].toDouble())),
          height: scaleToImage(exp(boxPrediction[3].toDouble())),
        ).intersect(Offset.zero & input.imageSize);

        if (box.width <= 0 || box.height <= 0) continue;

        final landmarkDistance = level.kps[predictionIndex];
        final landmarks = List<Offset>.generate(5, (index) {
          final x = scaleToImage(cellX + landmarkDistance[index * 2]);
          final y = scaleToImage(cellY + landmarkDistance[index * 2 + 1]);
          return Offset(
            x.clamp(0.0, input.imageSize.width).toDouble(),
            y.clamp(0.0, input.imageSize.height).toDouble(),
          );
        });

        candidates.add(
          YunetDetectedFace(
            box: box,
            score: score,
            leftEye: landmarks[0],
            rightEye: landmarks[1],
            noseTip: landmarks[2],
            mouthLeft: landmarks[3],
            mouthRight: landmarks[4],
          ),
        );
      }
    }

    nonMaximumSuppression(candidates, iouThreshold: nmsThreshold);
    return candidates;
  }

  /// Removes duplicate/overlapping face detections:
  /// when two boxes overlap too much, the one with the higher score is kept and the other is dropped.
  static void nonMaximumSuppression(List<YunetDetectedFace> faces, {double iouThreshold = 0.4}) {
    faces.sort((a, b) => b.score.compareTo(a.score));

    var keptCount = 0;
    candidates:
    for (final candidate in faces) {
      for (var k = 0; k < keptCount; k++) {
        if (intersectionOverUnion(candidate.box, faces[k].box) > iouThreshold) {
          continue candidates; // overlaps a kept box — drop it
        }
      }
      faces[keptCount++] = candidate;
    }
    faces.length = keptCount;
  }

  /// Returns the overlap over the union area (the total area covered by either rectangle) as a fraction [0-1].
  static double intersectionOverUnion(Rect a, Rect b) {
    final intersection = a.intersect(b);
    if (intersection.width <= 0 || intersection.height <= 0) return 0;
    final intersectionArea = intersection.width * intersection.height;
    final unionArea = a.width * a.height + b.width * b.height - intersectionArea;
    return unionArea <= 0 ? 0 : intersectionArea / unionArea;
  }
}
