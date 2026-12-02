import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_face_detection/src/recognizer/face_not_embeddable_error.dart';
import 'package:phloreto_face_detection/src/recognizer/face_recognizer.dart';

void main() {
  test('L2 normalises an embedding in place', () {
    final vector = Float32List.fromList([3, 4]);

    FaceRecognizer.l2Normalize(vector);

    expect(vector[0], closeTo(0.6, 1e-6));
    expect(vector[1], closeTo(0.8, 1e-6));
  });

  test('rejects a zero-length embedding during normalisation', () {
    expect(() => FaceRecognizer.l2Normalize(Float32List(4)), throwsA(isA<FaceEmbeddingException>()));
  });
}
