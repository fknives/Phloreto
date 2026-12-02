import 'dart:math';

import 'package:onnxruntime_v2/onnxruntime_v2.dart';

import '../failures.dart';

/// The three strides YuNet predicts at.
const List<int> kYunetStrides = [8, 16, 32];

double _clampUnit(double value) => min(1.0, max(0.0, value));

/// Decodes the YuNet model output into one [YunetLevelOutput] per stride.
///
/// YuNet returns twelve named tensors: `cls_{8,16,32}`, `obj_{8,16,32}`,
/// `bbox_{8,16,32}` and `kps_{8,16,32}`. Each has shape `[1, anchors, C]`.
class YunetOutput {
  factory YunetOutput.fromRaw(List<OrtValue?> outputs, {required List<String> outputNames, required int inputSize}) {
    final tensors = _namedTensors(outputs, outputNames);

    final levels = <YunetLevelOutput>[];
    for (final stride in kYunetStrides) {
      final cls = tensors['cls_$stride'];
      final obj = tensors['obj_$stride'];
      final bbox = tensors['bbox_$stride'];
      final kps = tensors['kps_$stride'];
      if (cls == null || obj == null || bbox == null || kps == null) {
        throw FaceProcessingException(
          'YuNet did not return the stride-$stride heads.',
          code: FaceProcessingErrorCode.detection,
        );
      }

      if (inputSize % stride != 0) {
        throw FaceProcessingException(
          'Cannot infer the YuNet grid for a $inputSize input at stride $stride.',
          code: FaceProcessingErrorCode.detection,
        );
      }
      final gridWidth = inputSize ~/ stride;
      final totalAnchors = gridWidth * gridWidth;
      if (cls.length != totalAnchors ||
          obj.length != totalAnchors ||
          bbox.length != totalAnchors ||
          kps.length != totalAnchors) {
        throw FaceProcessingException(
          'YuNet stride-$stride heads do not contain $totalAnchors anchors.',
          code: FaceProcessingErrorCode.detection,
        );
      }

      final scores = List<double>.generate(
        totalAnchors,
        (index) => sqrt(_clampUnit(cls[index].first.toDouble()) * _clampUnit(obj[index].first.toDouble())),
      );

      levels.add(YunetLevelOutput(stride: stride, gridWidth: gridWidth, scores: scores, bbox: bbox, kps: kps));
    }

    levels.sort((a, b) => a.stride.compareTo(b.stride));
    return YunetOutput(levels: levels);
  }

  YunetOutput({required this.levels});

  final List<YunetLevelOutput> levels;
}

/// YuNet predictions for one stride, with the batch dimension already dropped.
///
/// `scores` is the combined classification/objectness score per anchor.
/// `bbox` is `[dx, dy, logW, logH]`: the box-centre offset and the log-space
/// width/height relative to the anchor cell, shaped `[anchors, 4]`.
/// `kps` is 5 landmarks * (x, y) from the anchor cell origin, shaped `[anchors, 10]`.
class YunetLevelOutput {
  YunetLevelOutput({
    required this.stride,
    required this.gridWidth,
    required this.scores,
    required this.bbox,
    required this.kps,
  });

  final int stride;
  final int gridWidth;

  final List<double> scores;
  final List<List<num>> bbox;
  final List<List<num>> kps;

  int get totalAnchors => gridWidth * gridWidth;
}

/// Maps YuNet's named outputs to their rows.
Map<String, List<List<num>>> _namedTensors(List<OrtValue?> outputs, List<String> outputNames) {
  if (outputs.length != outputNames.length) {
    throw _createException(_TensorError.unexpectedLength, "${outputs.length}/ ${outputNames.length}");
  }

  final tensors = <String, List<List<num>>>{};

  for (var i = 0; i < outputs.length; i++) {
    final name = outputNames[i];
    final output = outputs[i];
    if (output is! OrtValueTensor) {
      throw _createException(_TensorError.nonTensorOutput, name);
    }

    Object? value;
    try {
      value = output.value;
    } catch (error) {
      throw _createException(_TensorError.couldNotReadOutput, "$name: $error");
    }

    tensors[name] = _rows(value, name);
  }

  return tensors;
}

/// Flattens `[1, anchors, C]` into `[anchors][C]`.
List<List<num>> _rows(Object? value, String name) {
  if (value is! List || value.isEmpty || value.first is! List) {
    throw _createException(_TensorError.nonNumericRow, name);
  }

  // YuNet returns [1, anchors, C]; drop the batch dimension.
  value = value.first as List;

  final rows = <List<num>>[];
  for (final row in value) {
    if (row is! List) throw _createException(_TensorError.nonNumericRow, name);
    final values = <num>[];
    for (final item in row) {
      if (item is! num) throw _createException(_TensorError.nonNumericRow, name);
      values.add(item);
    }
    rows.add(values);
  }
  return rows;
}

enum _TensorError { unexpectedLength, nonTensorOutput, couldNotReadOutput, nonNumericRow }

FaceProcessingException _createException(_TensorError error, String extra) => switch (error) {
  _TensorError.unexpectedLength => throw FaceProcessingException(
    'YuNet returned different number of items than expected output names. ($extra)',
    code: FaceProcessingErrorCode.detection,
  ),
  _TensorError.nonTensorOutput => throw FaceProcessingException(
    'YuNet output "$extra" is not a tensor.',
    code: FaceProcessingErrorCode.detection,
  ),
  _TensorError.couldNotReadOutput => throw FaceProcessingException(
    'Could not read the YuNet output "$extra"',
    code: FaceProcessingErrorCode.detection,
    cause: error,
  ),
  _TensorError.nonNumericRow => throw FaceProcessingException(
    'YuNet output "$extra" does not contain numeric rows.',
    code: FaceProcessingErrorCode.detection,
  ),
};
