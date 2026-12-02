import 'dart:ui';

class YunetDetectedFace {
  YunetDetectedFace({
    required this.box,
    required this.score,
    required this.leftEye,
    required this.rightEye,
    required this.noseTip,
    required this.mouthLeft,
    required this.mouthRight,
  });

  /// Bounding box, clamped to the source image.
  final Rect box;

  /// Detector confidence in the range 0..1.
  final double score;

  final Offset leftEye;
  final Offset rightEye;
  final Offset noseTip;
  final Offset mouthLeft;
  final Offset mouthRight;
}

class YunetDetectedFaceResult {
  YunetDetectedFaceResult({required this.faces, required this.imageSize});

  final List<YunetDetectedFace> faces;
  final Size imageSize;
}
