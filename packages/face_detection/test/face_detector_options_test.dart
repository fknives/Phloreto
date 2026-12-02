import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_face_detection/face_detection.dart';

void main() {
  test('Given thresholds Then they are stored on the options', () {
    const options = FaceDetectorOptions(minScore: 0.5, nmsThreshold: 0.9);

    expect(options.minScore, 0.5);
    expect(options.nmsThreshold, 0.9);
  });
}
