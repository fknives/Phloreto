import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:phloreto_face_detection/src/recognizer/face_not_embeddable_error.dart';
import 'package:phloreto_face_detection/src/recognizer/sface_input.dart';

void main() {
  test('Given incorrect width image Then it is rejected', () {
    final image = img.Image(width: kSfaceInputSize - 1, height: kSfaceInputSize);

    expect(() => SfaceInput.fromImage(image), throwsA(isA<FaceEmbeddingException>()));
  });

  test('Given incorrect height image Then it is rejected', () {
    final image = img.Image(width: kSfaceInputSize, height: kSfaceInputSize + 1);

    expect(() => SfaceInput.fromImage(image), throwsA(isA<FaceEmbeddingException>()));
  });

  test('Given a colored image Then raw RGB planes are written', () {
    final image = img.Image(width: kSfaceInputSize, height: kSfaceInputSize);
    img.fill(image, color: img.ColorRgb8(10, 20, 30));

    final input = SfaceInput.fromImage(image);
    const planeSize = kSfaceInputSize * kSfaceInputSize;

    expect(input.inputSize, kSfaceInputSize);
    expect(input.modelInput, hasLength(3 * planeSize));
    expect(input.modelInput[0], closeTo(10, 1e-6));
    expect(input.modelInput[planeSize], closeTo(20, 1e-6));
    expect(input.modelInput[2 * planeSize], closeTo(30, 1e-6));
  });
}
