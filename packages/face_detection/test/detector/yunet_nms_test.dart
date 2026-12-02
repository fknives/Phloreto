import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_face_detection/src/detector/yunet_detected_face.dart';
import 'package:phloreto_face_detection/src/detector/yunet_detector.dart';

void main() {
  test('Given overlapping faces Then NMS keeps the highest-scoring one', () {
    final faces = [
      _face(const Rect.fromLTWH(0, 0, 10, 10), 0.8),
      _face(const Rect.fromLTWH(1, 1, 10, 10), 0.9),
      _face(const Rect.fromLTWH(50, 50, 10, 10), 0.7),
    ];

    YunetDetector.nonMaximumSuppression(faces, iouThreshold: 0.5);

    expect(faces, hasLength(2));
    expect(faces[0].score, 0.9);
    expect(faces[1].score, 0.7);
  });

  test('Given IoU at the threshold Then NMS does not drop a box', () {
    final atThreshold = [_face(const Rect.fromLTWH(0, 0, 10, 10), 0.9), _face(const Rect.fromLTWH(0, 0, 5, 10), 0.8)];

    YunetDetector.nonMaximumSuppression(atThreshold, iouThreshold: 0.5);

    expect(atThreshold, hasLength(2));
  });

  test('Given IoU below the threshold Then NMS does not drop a box', () {
    final belowThreshold = [
      _face(const Rect.fromLTWH(0, 0, 10, 10), 0.9),
      _face(const Rect.fromLTWH(0, 0, 5, 10), 0.8),
    ];

    YunetDetector.nonMaximumSuppression(belowThreshold, iouThreshold: 0.499);

    expect(belowThreshold, hasLength(1));
    expect(belowThreshold.single.score, 0.9);
  });
}

YunetDetectedFace _face(Rect box, double score) {
  return YunetDetectedFace(
    box: box,
    score: score,
    leftEye: Offset.zero,
    rightEye: Offset.zero,
    noseTip: Offset.zero,
    mouthLeft: Offset.zero,
    mouthRight: Offset.zero,
  );
}
