import 'package:flutter/services.dart';

import 'failures.dart';
import 'model_constants.dart';

/// The two ONNX models needed to detect, align and embed a face.
class FaceModel {
  const FaceModel({required this.detector, required this.recognizer});

  final Uint8List detector;
  final Uint8List recognizer;

  static Future<FaceModel> loadDefaultModels() async {
    try {
      final assets = rootBundle;
      final modelsRaw = await Future.wait([assets.load(yunetAsset), assets.load(sfaceAsset)]);
      final models = modelsRaw
          .map((data) => data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes))
          .toList(growable: false);
      final detector = models[0];
      final recognizer = models[1];

      return FaceModel(detector: detector, recognizer: recognizer);
    } catch (error) {
      throw FaceProcessingException(
        'Could not load the bundled face models: $error',
        code: FaceProcessingErrorCode.modelLoad,
        cause: error,
      );
    }
  }
}
