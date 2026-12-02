import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:phloreto_face_detection/face_detection.dart';
import 'package:phloreto_face_detection/src/detector/yunet_input.dart';

void main() {
  test('Given a landscape image Then it is letterboxed on a black canvas', () {
    final image = img.Image(width: 4, height: 2);
    img.fill(image, color: img.ColorRgb8(255, 255, 255));

    const inputSize = 8;
    final input = YunetInput.fromImage(image, inputSize: inputSize);

    expect(input.canvasToImageScale, closeTo(0.5, 1e-9));
    expect(input.modelInput, hasLength(3 * inputSize * inputSize));

    const planeSize = inputSize * inputSize;
    // White BGR pixel, raw 0..255.
    expect(input.modelInput[0], closeTo(255, 1e-6));
    expect(input.modelInput[planeSize], closeTo(255, 1e-6));
    expect(input.modelInput[2 * planeSize], closeTo(255, 1e-6));

    // Row 5 is outside the 4-row resized image, so it must be padding.
    expect(input.modelInput[5 * inputSize], 0);
    expect(input.modelInput[planeSize + 5 * inputSize], 0);
    expect(input.modelInput[2 * planeSize + 5 * inputSize], 0);
  });

  test('Given a portrait image Then it is letterboxed on the right edge', () {
    final image = img.Image(width: 2, height: 4);
    img.fill(image, color: img.ColorRgb8(0, 0, 0));

    const inputSize = 8;
    final input = YunetInput.fromImage(image, inputSize: inputSize);

    expect(input.canvasToImageScale, closeTo(0.5, 1e-9));

    const planeSize = inputSize * inputSize;

    // x = 5 is outside the 4-column resized image.
    expect(input.modelInput[5], 0);
    expect(input.modelInput[planeSize + 5], 0);
    expect(input.modelInput[2 * planeSize + 5], 0);
  });

  test('Given a colored image Then channels are written in BGR order', () {
    final image = img.Image(width: 2, height: 2);
    img.fill(image, color: img.ColorRgb8(10, 20, 30));

    const inputSize = 4;
    final input = YunetInput.fromImage(image, inputSize: inputSize);
    const planeSize = inputSize * inputSize;

    expect(input.modelInput[0], closeTo(30, 1e-6));
    expect(input.modelInput[planeSize], closeTo(20, 1e-6));
    expect(input.modelInput[2 * planeSize], closeTo(10, 1e-6));
  });

  test('Given a square image Then the whole canvas is filled', () {
    final image = img.Image(width: 8, height: 8);
    img.fill(image, color: img.ColorRgb8(255, 255, 255));

    final input = YunetInput.fromImage(image, inputSize: 8);

    expect(input.canvasToImageScale, 1.0);
    for (final value in input.modelInput) {
      expect(value, closeTo(255, 1e-6));
    }
  });

  test('Given an extreme aspect ratio Then at least one pixel is kept', () {
    final image = img.Image(width: 1, height: 1000);

    final input = YunetInput.fromImage(image, inputSize: 8);

    expect(input.modelInput, hasLength(3 * 8 * 8));
    expect(input.canvasToImageScale, closeTo(125, 1e-6));
  });

  test('Given a palette image Then it is converted to BGR', () {
    final palette = img.PaletteUint8(1, 3)..setRgb(0, 10, 20, 30);
    final image = img.Image(width: 2, height: 2, palette: palette);
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        image.setPixelIndex(x, y, 0);
      }
    }

    const inputSize = 4;
    final input = YunetInput.fromImage(image, inputSize: inputSize);

    expect(input.modelInput, hasLength(3 * inputSize * inputSize));
    const planeSize = inputSize * inputSize;
    expect(input.modelInput[0], closeTo(30, 1e-6));
    expect(input.modelInput[planeSize], closeTo(20, 1e-6));
    expect(input.modelInput[2 * planeSize], closeTo(10, 1e-6));
  });

  test('Given a 1-bit image Then it is converted to 8-bit BGR', () {
    final image = img.Image(width: 2, height: 2, numChannels: 1, format: img.Format.uint1);
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        image.setPixelRgb(x, y, 1, 1, 1);
      }
    }

    const inputSize = 4;
    final input = YunetInput.fromImage(image, inputSize: inputSize);

    expect(input.modelInput, hasLength(3 * inputSize * inputSize));
    const planeSize = inputSize * inputSize;
    expect(input.modelInput[0], closeTo(255, 1e-6));
    expect(input.modelInput[planeSize], closeTo(255, 1e-6));
    expect(input.modelInput[2 * planeSize], closeTo(255, 1e-6));
  });

  test('Given a non-uniform 1-bit image Then the downscale keeps interpolated grey', () {
    final image = img.Image(width: 4, height: 1, numChannels: 1, format: img.Format.uint1);
    for (var x = 0; x < image.width; x++) {
      final value = x < 2 ? 0 : 1;
      image.setPixelRgb(x, 0, value, value, value);
    }

    const inputSize = 3;
    final input = YunetInput.fromImage(image, inputSize: inputSize);

    // 4 -> 3 px with linear blends the middle pixel to 0.33 * 255 ≈ 84.
    const planeSize = inputSize * inputSize;
    expect(input.modelInput[planeSize + 1], closeTo(84, 0.02));
  });

  test('Given an image without pixels Then it is rejected', () {
    final image = img.Image(width: 0, height: 0);

    expect(
      () => YunetInput.fromImage(image),
      throwsA(isA<FaceProcessingException>().having((error) => error.code, 'code', FaceProcessingErrorCode.detection)),
    );
  });
}
