import 'dart:typed_data';
import 'dart:ui';

/// One face found in an image, with its embedding.
class DetectedFace {
  const DetectedFace({required this.box, required this.score, required this.embedding});

  /// Bounding box, clamped to the source image.
  final Rect box;

  /// Detector confidence in the range 0..1.
  final double score;

  /// L2-normalised SFace embedding.
  final Float32List embedding;
}
