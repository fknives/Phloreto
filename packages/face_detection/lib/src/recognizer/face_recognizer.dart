import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart';
import 'package:onnxruntime_v2/onnxruntime_v2.dart';

import '../model_constants.dart';
import '../util/ort_env_helper.dart';
import 'face_not_embeddable_error.dart';
import 'sface_input.dart';

/// Wrapper around the SFace model to create an embedding from an aligned image.
class FaceRecognizer {
  factory FaceRecognizer.init(Uint8List modelBytes) {
    OrtEnvHelper.init();

    final options = OrtSessionOptions();
    try {
      options.setSessionExecutionMode(OrtSessionExecutionMode.ortSequential);
      options.setSessionGraphOptimizationLevel(GraphOptimizationLevel.ortEnableAll);
      final session = OrtSession.fromBuffer(modelBytes, options);
      debugPrint(
        '[sface] loaded model (${modelBytes.lengthInBytes} bytes), inputs: ${session.inputNames}, outputs: ${session.outputNames}',
      );

      return FaceRecognizer._(session);
    } finally {
      options.release();
    }
  }

  FaceRecognizer._(this._session);

  final OrtSession _session;
  bool _released = false;

  Future<void> dispose() async {
    if (_released) return;
    _released = true;
    await _session.release();
  }

  Future<Float32List> recognize(Image image) async {
    final input = SfaceInput.fromImage(image);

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
      return _decodeEmbedding(outputs);
    } finally {
      for (final output in outputs) {
        output?.release();
      }
    }
  }

  static Float32List _decodeEmbedding(List<OrtValue?> outputs) {
    if (outputs.isEmpty) {
      throw const FaceEmbeddingException('SFace returned no outputs.');
    }
    final output = outputs.first;
    if (output is! OrtValueTensor) {
      throw const FaceEmbeddingException('SFace returned an unexpected output type.');
    }

    final embedding = _flatten(output);
    l2Normalize(embedding);
    return embedding;
  }

  static Float32List _flatten(OrtValue output) {
    int length = 0;
    final embedding = Float32List(sfaceEmbeddingSize);

    void process(dynamic item) {
      if (length >= embedding.length) {
        return;
      }
      if (item is num) {
        embedding[length++] = item.toDouble();
      } else if (item is List) {
        item.forEach(process);
      }
    }

    process(output.value);
    if (length != sfaceEmbeddingSize) {
      throw FaceEmbeddingException('SFace returned $length values; expected $sfaceEmbeddingSize.');
    }

    return embedding;
  }

  /// Shrinks a face embedding so its overall vector "length" becomes 1, making it a comparable unit.
  ///   At the end the vector will be v₁² + v₂² + ... + vₙ² = 1.
  ///
  /// Face features can come out different sizes because of lighting, blur, or exposure,
  /// so normalizing removes that size difference and leaves only the pattern that actually identifies a face.
  ///
  /// It does this by dividing every value by the vector's L2 length: `sqrt(sum of squares)`.
  /// With unit-length vectors, cosine similarity and Euclidean distance agree, so match thresholds are easier to reason about.
  static void l2Normalize(Float32List vector) {
    var sum = 0.0;
    for (final value in vector) {
      sum += value * value;
    }
    if (sum == 0) {
      throw const FaceEmbeddingException('SFace returned a zero-length embedding.');
    }
    final norm = sqrt(sum);
    for (var i = 0; i < vector.length; i++) {
      vector[i] /= norm;
    }
    return;
  }
}
