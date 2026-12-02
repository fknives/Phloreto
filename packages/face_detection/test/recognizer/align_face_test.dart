import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:phloreto_face_detection/src/detector/yunet_detected_face.dart';
import 'package:phloreto_face_detection/src/recognizer/align_face.dart';
import 'package:phloreto_face_detection/src/recognizer/sface_input.dart' show kSfaceInputSize;
import 'package:phloreto_face_detection/src/recognizer/face_not_embeddable_error.dart';

void main() {
  test('Given image is already aligned Then the output is basically the same image', () {
    final source = _coordinateGradient();

    final aligned = alignFace(source, _detectedFace(kFaceAlignmentTemplate));
    _writeImageToFile(source, "identity.jpg");
    _writeImageToFile(aligned, "identity_aligned.jpg");

    expect(aligned.width, kSfaceInputSize);
    expect(aligned.height, kSfaceInputSize);
    for (var y = 0; y < aligned.height; y++) {
      for (var x = 0; x < aligned.width; x++) {
        final expected = source.getPixel(x, y);
        final actual = aligned.getPixel(x, y);
        expect(actual.r, closeTo(expected.r, 1));
        expect(actual.g, closeTo(expected.g, 1));
        expect(actual.b, closeTo(expected.b, 1));
      }
    }
  });

  test('Given translated image Then the output is cropped', () {
    const offset = Offset(13, 17);
    final base = _coordinateGradient();

    final padded = img.Image(width: kSfaceInputSize + 40, height: kSfaceInputSize + 40);
    img.compositeImage(padded, base, dstX: offset.dx.toInt(), dstY: offset.dy.toInt());

    final aligned = alignFace(padded, _detectedFace([for (final point in kFaceAlignmentTemplate) point + offset]));
    _writeImageToFile(padded, "padded.jpg");
    _writeImageToFile(aligned, "padded_aligned.jpg");

    // The padded region is black, so compare only well inside the crop.
    const pad = 4;
    for (var y = pad; y < aligned.height - pad; y++) {
      for (var x = pad; x < aligned.width - pad; x++) {
        final expected = base.getPixel(x, y);
        final actual = aligned.getPixel(x, y);
        expect(actual.r, closeTo(expected.r, 2));
        expect(actual.g, closeTo(expected.g, 2));
        expect(actual.b, closeTo(expected.b, 2));
      }
    }
  });

  test('Given scaled, rotated, translated image Then the landmarks are matched to the face template', () {
    const scale = 1.5;
    const angle = 0.35;
    const tx = 40.0;
    const ty = 30.0;
    final a = scale * math.cos(angle);
    final b = scale * math.sin(angle);

    Offset forward(Offset point) => Offset(a * point.dx - b * point.dy + tx, b * point.dx + a * point.dy + ty);

    final canvas = img.Image(width: 300, height: 300);
    final transformed = [for (final point in kFaceAlignmentTemplate) forward(point)];
    for (final point in transformed) {
      final cx = point.dx.round();
      final cy = point.dy.round();
      img.fillRect(canvas, x1: cx - 2, y1: cy - 2, x2: cx + 2, y2: cy + 2, color: img.ColorRgb8(255, 255, 255));
    }

    final aligned = alignFace(canvas, _detectedFace(transformed));
    _writeImageToFile(canvas, "transformed.jpg");
    _writeImageToFile(aligned, "transformed_aligned.jpg");

    for (final point in kFaceAlignmentTemplate) {
      final pixel = aligned.getPixel(point.dx.round(), point.dy.round());
      expect(pixel.r, greaterThan(240));
      expect(pixel.g, greaterThan(240));
      expect(pixel.b, greaterThan(240));
    }
  });

  test('Given incorrect landmarks Then alignment rejects them', () {
    final source = img.Image(width: kSfaceInputSize, height: kSfaceInputSize);
    const point = Offset(10, 10);
    final face = _detectedFace(List.filled(5, point));

    expect(() => alignFace(source, face), throwsA(isA<FaceAlignmentException>()));
  });

  test('Given out-of-bounds landmarks Then the output is black', () {
    final source = _coordinateGradient();
    const outside = Offset(10000, 10000);
    final face = _detectedFace([for (final point in kFaceAlignmentTemplate) point + outside]);

    final aligned = alignFace(source, face);
    _writeImageToFile(source, "outofbounds.jpg");
    _writeImageToFile(aligned, "outofbounds_aligned.jpg");

    var nonBlack = 0;
    for (var y = 0; y < aligned.height; y++) {
      for (var x = 0; x < aligned.width; x++) {
        final pixel = aligned.getPixel(x, y);
        if (pixel.r != 0 || pixel.g != 0 || pixel.b != 0) {
          nonBlack++;
        }
      }
    }

    expect(nonBlack, 0);
  });

  test('Given a face one quarter inside the source (red) Then one quarter is red and the rest black in the output', () {
    // Shift the landmarks by half the crop on each axis,
    // so only the top-left quadrant of the aligned output samples inside the source.
    const shift = Offset(kSfaceInputSize / 2, kSfaceInputSize / 2);

    // Blue background; the part of the source the crop will actually sample is red,
    // so the surviving quarter is easy to spot against the blue.
    final source = img.Image(width: kSfaceInputSize, height: kSfaceInputSize);
    img.fill(source, color: img.ColorRgb8(0, 0, 255));
    img.fillRect(
      source,
      x1: shift.dx.toInt(),
      y1: shift.dy.toInt(),
      x2: kSfaceInputSize - 1,
      y2: kSfaceInputSize - 1,
      color: img.ColorRgb8(255, 0, 0),
    );

    final face = _detectedFace([for (final point in kFaceAlignmentTemplate) point + shift]);

    final aligned = alignFace(source, face);
    _writeImageToFile(source, 'quarter_source.jpg');
    _writeImageToFile(aligned, 'quarter_aligned.jpg');

    var red = 0;
    var black = 0;
    for (var y = 0; y < aligned.height; y++) {
      for (var x = 0; x < aligned.width; x++) {
        final pixel = aligned.getPixel(x, y);
        final isRed = pixel.r == 255 && pixel.g == 0 && pixel.b == 0;
        final isBlack = pixel.r == 0 && pixel.g == 0 && pixel.b == 0;
        if (isRed) {
          red++;
        } else if (isBlack) {
          black++;
        } else {
          fail('Expected only red or black at ($x, $y), got (${pixel.r}, ${pixel.g}, ${pixel.b})');
        }
      }
    }

    final total = kSfaceInputSize * kSfaceInputSize;

    // Allow ±1 row/column of drift at the quadrant boundary from float rounding.
    expect(red, closeTo(total / 4, 2 * kSfaceInputSize));
    expect(black, total - red);
  });

  test('Given negative out-of-bounds landmarks Then only the overlapping quarter survives', () {
    // Negative shift mirrors the quarter test:
    // the crop samples the top-left quadrant of the source, so the bottom-right quarter of the output remains.
    const shift = Offset(-kSfaceInputSize / 2, -kSfaceInputSize / 2);

    final source = img.Image(width: kSfaceInputSize, height: kSfaceInputSize);
    img.fill(source, color: img.ColorRgb8(0, 0, 255));
    img.fillRect(
      source,
      x1: 0,
      y1: 0,
      x2: kSfaceInputSize ~/ 2 - 1,
      y2: kSfaceInputSize ~/ 2 - 1,
      color: img.ColorRgb8(255, 0, 0),
    );

    final face = _detectedFace([for (final point in kFaceAlignmentTemplate) point + shift]);
    final aligned = alignFace(source, face);
    _writeImageToFile(source, 'negative.jpg');
    _writeImageToFile(aligned, 'negative_aligned.jpg');

    var red = 0;
    var black = 0;
    for (var y = 0; y < aligned.height; y++) {
      for (var x = 0; x < aligned.width; x++) {
        final pixel = aligned.getPixel(x, y);
        final isRed = pixel.r == 255 && pixel.g == 0 && pixel.b == 0;
        final isBlack = pixel.r == 0 && pixel.g == 0 && pixel.b == 0;
        if (isRed) {
          red++;
        } else if (isBlack) {
          black++;
        } else {
          fail('Expected only red or black at ($x, $y), got (${pixel.r}, ${pixel.g}, ${pixel.b})');
        }
      }
    }

    final total = kSfaceInputSize * kSfaceInputSize;
    expect(red, closeTo(total / 4, 2 * kSfaceInputSize));
    expect(black, total - red);
  });

  test('Given a non-square source Then width and height are not swapped', () {
    // 150x200 source:
    // the crop sits at (0, 50) and is fully inside the real image,
    // but its bottom (50 + 112 = 162) pokes past a swapped height of 150,
    // so transposing width/height would wrongly clip the bottom rows.
    const sourceWidth = 150;
    const sourceHeight = 200;
    const box = Offset(0, 50);

    final source = img.Image(width: sourceWidth, height: sourceHeight);
    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        // red = row index (one more per row), green/blue = horizontal position gradient.
        source.setPixelRgb(x, y, y, x, source.width - 1 - x);
      }
    }

    // Outline the exact 112x112 region the crop samples, so its position on the source is obvious.
    img.drawRect(
      source,
      x1: box.dx.toInt(),
      y1: box.dy.toInt(),
      x2: box.dx.toInt() + kSfaceInputSize - 1,
      y2: box.dy.toInt() + kSfaceInputSize - 1,
      color: img.ColorRgb8(255, 0, 0),
      thickness: 2,
      blend: img.BlendMode.direct,
    );

    final face = _detectedFace([for (final point in kFaceAlignmentTemplate) point + box]);
    final aligned = alignFace(source, face);
    _writeImageToFile(source, 'nonsquare.jpg');
    _writeImageToFile(aligned, 'nonsquare_aligned.jpg');

    for (var y = 0; y < aligned.height; y++) {
      for (var x = 0; x < aligned.width; x++) {
        final actual = aligned.getPixel(x, y);
        final expected = source.getPixel(x + box.dx.toInt(), y + box.dy.toInt());
        expect(actual.r, closeTo(expected.r, 1));
        expect(actual.g, closeTo(expected.g, 1));
        expect(actual.b, closeTo(expected.b, 1));
      }
    }
  });

  test('Given a half-pixel shift Then bilinear sampling averages neighbouring columns', () {
    // Alternate black/white columns; a 0.5px shift must land halfway (≈127.5).
    const shift = Offset(0.5, 0);

    final source = img.Image(width: kSfaceInputSize, height: kSfaceInputSize);
    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final value = x.isEven ? 0 : 255;
        source.setPixelRgb(x, y, value, value, value);
      }
    }

    final face = _detectedFace([for (final point in kFaceAlignmentTemplate) point + shift]);
    final aligned = alignFace(source, face);
    _writeImageToFile(source, 'subpixel_source.jpg');
    _writeImageToFile(aligned, 'subpixel_aligned.jpg');

    for (var y = 0; y < aligned.height; y++) {
      for (var x = 0; x < aligned.width - 1; x++) {
        final pixel = aligned.getPixel(x, y);
        expect(pixel.r, closeTo(127.5, 1));
        expect(pixel.g, closeTo(127.5, 1));
        expect(pixel.b, closeTo(127.5, 1));
      }
    }

    // The rightmost column clamps to the last source column, so no blending.
    for (var y = 0; y < aligned.height; y++) {
      expect(aligned.getPixel(aligned.width - 1, y).r, 255);
    }
  });
}

/// Builds the deterministic 112×112 RGB source used by the alignment tests, where every pixel encodes its own position:
/// red = `2 * x`, green = `2 * y`, blue = `(x + y) % 256`.
///
/// Because a pixel's colour uniquely identifies where it was sampled from,
/// a wrong offset, rotation, or scale in [alignFace] surfaces as a colour mismatch instead of passing unnoticed.
/// Both gradients are smooth and monotonic, so bilinear interpolation stays within the tests' small tolerances.
///
/// The `2×` scaling keeps every channel in `0..255` for the 112 px crop
/// (max value `2 * 111 = 222`).
img.Image _coordinateGradient() {
  final image = img.Image(width: kSfaceInputSize, height: kSfaceInputSize);
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      image.setPixelRgb(x, y, x * 2, y * 2, (x + y) % 256);
    }
  }
  return image;
}

YunetDetectedFace _detectedFace(List<Offset> points) {
  final left = points.map((point) => point.dx).reduce(math.min);
  final top = points.map((point) => point.dy).reduce(math.min);
  final right = points.map((point) => point.dx).reduce(math.max);
  final bottom = points.map((point) => point.dy).reduce(math.max);

  return YunetDetectedFace(
    box: Rect.fromLTRB(left, top, right, bottom),
    score: 1,
    leftEye: points[0],
    rightEye: points[1],
    noseTip: points[2],
    mouthLeft: points[3],
    mouthRight: points[4],
  );
}

/// Utility function if you have a hard time visualizing what images the tests use
void _writeImageToFile(img.Image image, String name) {
  final directory = "test_visualisations/recognizer_outputs";
  Directory(directory).createSync(recursive: true);
  final file = File("$directory/$name");
  file.writeAsBytesSync(img.encodeJpg(image), flush: true);
  debugPrint("Wrote image: ${file.absolute.path}");
}
