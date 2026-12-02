import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:phloreto_face_detection/face_detection.dart';
import 'package:phloreto_face_detection/src/detector/yunet_detector.dart';
import 'package:phloreto_face_detection/src/detector/yunet_input.dart';
import 'package:phloreto_face_detection/src/detector/yunet_output.dart';

void main() {
  test('Given YuNet output tensors Then boxes and landmarks are decoded', () {
    final input = YunetInput.fromImage(img.Image(width: 8, height: 8), inputSize: 8);
    final output = _output(
      scores: [0.9],
      bbox: [
        [0.5, 0.5, math.log(0.5), math.log(0.5)],
      ],
      kps: [
        [0, 0, 1, 0, 0.5, 0.5, 0, 1, 1, 1],
      ],
    );

    final faces = YunetDetector.processOutput(output: output, input: input, scoreThreshold: 0.5, nmsThreshold: 0.4);

    expect(faces, hasLength(1));
    final face = faces.single;
    expect(face.score, closeTo(0.9, 1e-9));
    expect(face.box, const Rect.fromLTRB(2, 2, 6, 6));
    expect(face.leftEye, const Offset(0, 0));
    expect(face.rightEye, const Offset(8, 0));
    expect(face.noseTip, const Offset(4, 4));
    expect(face.mouthLeft, const Offset(0, 8));
    expect(face.mouthRight, const Offset(8, 8));
  });

  test('Given detections below the score threshold Then they are filtered out', () {
    final input = YunetInput.fromImage(img.Image(width: 8, height: 8), inputSize: 8);
    final output = _output(
      scores: [0.9, 0.4],
      bbox: [
        [0.5, 0.5, 0, 0],
        [0.5, 0.5, 0, 0],
      ],
      kps: [
        [0, 0, 1, 0, 0.5, 0.5, 0, 1, 1, 1],
        [0, 0, 1, 0, 0.5, 0.5, 0, 1, 1, 1],
      ],
    );

    final faces = YunetDetector.processOutput(output: output, input: input, scoreThreshold: 0.5, nmsThreshold: 0.4);

    expect(faces, hasLength(1));
    expect(faces.single.score, closeTo(0.9, 1e-9));
  });

  test('Given a box with no area Then it is dropped', () {
    final input = YunetInput.fromImage(img.Image(width: 8, height: 8), inputSize: 8);
    final output = _output(
      scores: [0.9],
      bbox: [
        [0.5, 0.5, -100, -100],
      ],
      kps: [
        [0, 0, 1, 0, 0.5, 0.5, 0, 1, 1, 1],
      ],
    );

    final faces = YunetDetector.processOutput(output: output, input: input, scoreThreshold: 0.5, nmsThreshold: 0.4);

    expect(faces, isEmpty);
  });

  test('Given landmarks outside the image Then they are clamped to the image bounds', () {
    final input = YunetInput.fromImage(img.Image(width: 8, height: 8), inputSize: 8);
    final output = _output(
      scores: [0.9],
      bbox: [
        [0.5, 0.5, 0, 0],
      ],
      kps: [
        [-1, -1, 2, -1, 0.5, 2, -1, 3, 2, 2],
      ],
    );

    final face = YunetDetector.processOutput(
      output: output,
      input: input,
      scoreThreshold: 0.5,
      nmsThreshold: 0.4,
    ).single;

    expect(face.leftEye, const Offset(0, 0));
    expect(face.rightEye, const Offset(8, 0));
    expect(face.noseTip, const Offset(4, 8));
    expect(face.mouthLeft, const Offset(0, 8));
    expect(face.mouthRight, const Offset(8, 8));
  });

  test('Given a non-positive canvas scale Then processing is rejected', () {
    final output = _output(
      scores: [0.9],
      bbox: [
        [0.5, 0.5, 0, 0],
      ],
      kps: [
        [0, 0, 1, 0, 0.5, 0.5, 0, 1, 1, 1],
      ],
    );

    expect(
      () => YunetDetector.processOutput(
        output: output,
        input: _InvalidScaleInput(),
        scoreThreshold: 0.5,
        nmsThreshold: 0.4,
      ),
      throwsA(isA<FaceProcessingException>().having((error) => error.code, 'code', FaceProcessingErrorCode.detection)),
    );
  });
}

class _InvalidScaleInput implements YunetInput {
  @override
  final Float32List modelInput = Float32List(0);

  @override
  final double canvasToImageScale = 0;

  @override
  final int inputSize = 8;

  @override
  final Size imageSize = const Size(8, 8);
}

YunetOutput _output({
  required List<double> scores,
  required List<List<num>> bbox,
  required List<List<num>> kps,
  int stride = 8,
  int gridWidth = 1,
}) {
  return YunetOutput(
    levels: [YunetLevelOutput(stride: stride, gridWidth: gridWidth, scores: scores, bbox: bbox, kps: kps)],
  );
}
