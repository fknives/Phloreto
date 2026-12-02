import 'dart:math';
import 'dart:ui';

import 'package:image/image.dart';

import '../detector/yunet_detected_face.dart';
import 'face_not_embeddable_error.dart';
import 'sface_input.dart';

Image alignFace(Image source, YunetDetectedFace detectedFace) {
  final transform = _SimilarityTransform.estimate([
    detectedFace.leftEye,
    detectedFace.rightEye,
    detectedFace.noseTip,
    detectedFace.mouthLeft,
    detectedFace.mouthRight,
  ]);

  final width = source.width;
  final height = source.height;
  final aligned = Image(width: _kAlignmentInputSize, height: _kAlignmentInputSize, numChannels: 3);

  for (var y = 0; y < _kAlignmentInputSize; y++) {
    final dy = y - transform.ty;
    for (var x = 0; x < _kAlignmentInputSize; x++) {
      final dx = x - transform.tx;
      final sourceX = (transform.a * dx + transform.b * dy) / transform.scaleSquared;
      final sourceY = (-transform.b * dx + transform.a * dy) / transform.scaleSquared;

      if (sourceX < 0 || sourceY < 0 || sourceX >= width || sourceY >= height) {
        aligned.setPixelRgb(x, y, 0, 0, 0);
        continue;
      }

      final (r, g, b) = _getBlendFromSource(
        source: source,
        height: height,
        width: width,
        calculatedSourceX: sourceX,
        calculatedSourceY: sourceY,
      );
      aligned.setPixelRgb(x, y, r, g, b);
    }
  }

  return aligned;
}

/// The canonical 112×112 ArcFace landmark template shared by ArcFace and SFace,
/// in the order: left eye, right eye, nose tip, mouth left, mouth right.
const List<Offset> kFaceAlignmentTemplate = [
  Offset(38.2946, 51.6963),
  Offset(73.5318, 51.5014),
  Offset(56.0252, 71.7366),
  Offset(41.5493, 92.3655),
  Offset(70.7299, 92.2041),
];

final _kAlignmentMeanOffset = _calculateMeanOffset(kFaceAlignmentTemplate);

final List<Offset> _kCenteredAlignmentTemplate = kFaceAlignmentTemplate
    .map((it) => it - _kAlignmentMeanOffset)
    .toList();

/// Edge length of the aligned crop the recognizer expects.
const int _kAlignmentInputSize = kSfaceInputSize;

(int, int, int) _getBlendFromSource({
  required Image source,
  required int width,
  required int height,
  required double calculatedSourceX,
  required double calculatedSourceY,
}) {
  final x0 = calculatedSourceX.floor();
  final y0 = calculatedSourceY.floor();
  final x1 = min(x0 + 1, width - 1);
  final y1 = min(y0 + 1, height - 1);

  final topLeft = source.getPixel(x0, y0);
  final topRight = source.getPixel(x1, y0);
  final bottomLeft = source.getPixel(x0, y1);
  final bottomRight = source.getPixel(x1, y1);

  final rightWeight = calculatedSourceX - x0;
  final leftWeight = 1 - rightWeight;
  final bottomWeight = calculatedSourceY - y0;
  final topWeight = 1 - bottomWeight;

  int blend(num a, num b, num c, num d) {
    final top = a * leftWeight + b * rightWeight;
    final bottom = c * leftWeight + d * rightWeight;
    return (top * topWeight + bottom * bottomWeight).round();
  }

  return (
    blend(topLeft.r, topRight.r, bottomLeft.r, bottomRight.r),
    blend(topLeft.g, topRight.g, bottomLeft.g, bottomRight.g),
    blend(topLeft.b, topRight.b, bottomLeft.b, bottomRight.b),
  );
}

/// `target = scale * rotation * source + translation`, in 2D.
class _SimilarityTransform {
  /// Least-squares best fit.
  /// What rotation, uniform scale and translation maps source to target.
  factory _SimilarityTransform.estimate(List<Offset> source) {
    final sourceMean = _calculateMeanOffset(source);

    var totalSourceCenteredSquared = 0.0;
    var dot = 0.0; // s.distance * t.distance * cos(angle)
    var cross = 0.0; // s.distance * t.distance * sin(angle)
    for (var i = 0; i < source.length; i++) {
      final sourceCenteredOffset = source[i] - sourceMean;
      final sx = sourceCenteredOffset.dx;
      final sy = sourceCenteredOffset.dy;
      final targetCenteredOffset = _kCenteredAlignmentTemplate[i];
      final tx = targetCenteredOffset.dx;
      final ty = targetCenteredOffset.dy;

      totalSourceCenteredSquared += sourceCenteredOffset.distanceSquared;
      dot += sx * tx + sy * ty;
      cross += sx * ty - sy * tx;
    }

    if (totalSourceCenteredSquared < 1e-9) {
      throw const FaceAlignmentException('Cannot align a face whose landmarks are all identical.');
    }

    final a = dot / totalSourceCenteredSquared; // a = t.distance / s.distance * cos(angle) => scale * cos(angle)
    final b = cross / totalSourceCenteredSquared; // b = t.distance / s.distance * sin(angle) => scale * sin(angle)

    return _SimilarityTransform(
      a,
      b,
      _kAlignmentMeanOffset.dx + b * sourceMean.dy - a * sourceMean.dx,
      _kAlignmentMeanOffset.dy - b * sourceMean.dx - a * sourceMean.dy,
    );
  }

  // scale^2 * (sin(angle)^2 + cos(angle)^2) => scale^2 * 1
  const _SimilarityTransform(this.a, this.b, this.tx, this.ty) : scaleSquared = a * a + b * b;

  /// `a = scale * cos(angle)`.
  final double a;

  /// `b = scale * sin(angle)`.
  final double b;

  final double tx;
  final double ty;

  final double scaleSquared;
}

Offset _calculateMeanOffset(List<Offset> inputs) {
  var meanX = 0.0;
  var meanY = 0.0;
  for (var offset in inputs) {
    meanX += offset.dx;
    meanY += offset.dy;
  }
  meanX /= inputs.length;
  meanY /= inputs.length;
  return Offset(meanX, meanY);
}
