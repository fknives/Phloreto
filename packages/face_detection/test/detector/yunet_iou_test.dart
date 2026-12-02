import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_face_detection/src/detector/yunet_detector.dart';

void main() {
  test('Given two rectangles Then intersection over union is computed', () {
    const rect = Rect.fromLTWH(0, 0, 10, 10);

    expect(YunetDetector.intersectionOverUnion(rect, rect), 1.0);
    expect(YunetDetector.intersectionOverUnion(rect, const Rect.fromLTWH(50, 50, 10, 10)), 0.0);
    expect(YunetDetector.intersectionOverUnion(rect, const Rect.fromLTWH(5, 0, 10, 10)), closeTo(1 / 3, 1e-9));
    expect(YunetDetector.intersectionOverUnion(rect, const Rect.fromLTWH(10, 0, 10, 10)), 0.0);
  });
}
