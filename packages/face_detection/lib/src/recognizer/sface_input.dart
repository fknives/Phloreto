import 'dart:typed_data';

import 'package:image/image.dart';

import 'face_not_embeddable_error.dart';

class SfaceInput {
  factory SfaceInput.fromImage(Image image) {
    if (image.width != kSfaceInputSize || image.height != kSfaceInputSize) {
      throw FaceEmbeddingException('Expected image should be ${kSfaceInputSize}x$kSfaceInputSize.');
    }

    final rgb = image.getBytes(order: ChannelOrder.rgb);
    const planeSize = kSfaceInputSize * kSfaceInputSize;
    final input = Float32List(3 * planeSize);

    var pixel = 0;
    for (var i = 0; i < planeSize; i++, pixel += 3) {
      input[i] = rgb[pixel].toDouble();
      input[planeSize + i] = rgb[pixel + 1].toDouble();
      input[2 * planeSize + i] = rgb[pixel + 2].toDouble();
    }

    return SfaceInput(input, inputSize: kSfaceInputSize);
  }

  const SfaceInput(this.modelInput, {required this.inputSize});

  final Float32List modelInput;
  final int inputSize;
}

/// SFace takes a 112×112 aligned RGB crop as raw 0..255 values;
/// the graph applies its own normalisation internally.
const int kSfaceInputSize = 112;
