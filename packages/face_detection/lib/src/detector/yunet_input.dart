import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart';

import '../failures.dart';

class YunetInput {
  factory YunetInput.fromImage(Image image, {int inputSize = defaultYunetInputSize}) {
    if (image.width == 0 || image.height == 0) {
      throw const FaceProcessingException('Image has no pixels.', code: FaceProcessingErrorCode.detection);
    }

    final source = image.format == Format.uint8 ? image : image.convert(format: Format.uint8);

    final int resizedWidth;
    final int resizedHeight;
    if (source.height > source.width) {
      resizedHeight = inputSize;
      resizedWidth = (source.width * inputSize / source.height).round().clamp(1, inputSize);
    } else {
      resizedHeight = (source.height * inputSize / source.width).round().clamp(1, inputSize);
      resizedWidth = inputSize;
    }

    final resized = copyResize(source, width: resizedWidth, height: resizedHeight, interpolation: Interpolation.linear);
    final rgb = (resized.hasPalette || resized.numChannels != 3)
        ? resized.convert(format: Format.uint8, numChannels: 3).getBytes(order: ChannelOrder.rgb)
        : resized.getBytes(order: ChannelOrder.rgb);

    final expectedBytes = resizedWidth * resizedHeight * 3;
    if (rgb.length < expectedBytes) {
      throw const FaceProcessingException(
        'Resized image did not produce RGB bytes.',
        code: FaceProcessingErrorCode.detection,
      );
    }

    // YuNet takes raw 0..255 BGR with no mean subtraction.
    // Float32List is zero-initialised, so the letterbox padding is already the black the detector expects.
    final planeSize = inputSize * inputSize;
    final modelInput = Float32List(3 * planeSize);

    var sourceOffset = 0;
    for (var y = 0; y < resizedHeight; y++) {
      final destinationRow = y * inputSize;
      for (var x = 0; x < resizedWidth; x++) {
        final destinationOffset = destinationRow + x;
        modelInput[destinationOffset] = rgb[sourceOffset + 2].toDouble(); // Blue plane
        modelInput[planeSize + destinationOffset] = rgb[sourceOffset + 1].toDouble(); // Green plane
        modelInput[2 * planeSize + destinationOffset] = rgb[sourceOffset].toDouble(); // Red plane
        sourceOffset += 3;
      }
    }

    return YunetInput._(
      modelInput: modelInput,
      canvasToImageScale: image.height / resizedHeight,
      inputSize: inputSize,
      imageSize: ui.Size(image.width.toDouble(), image.height.toDouble()),
    );
  }

  const YunetInput._({
    required this.modelInput,
    required this.canvasToImageScale,
    required this.inputSize,
    required this.imageSize,
  });

  /// Flat CHW float32 model input:
  /// 3 planes of inputSize² raw BGR values in 0..255.
  /// Letterbox padding is zero (black).
  final Float32List modelInput;

  /// `originalHeight / resizedHeight`, used to invert the letterbox scaling.
  final double canvasToImageScale;

  final int inputSize;
  final ui.Size imageSize;
}

/// YuNet's 2023mar ONNX export has a fixed 640×640 input.
const defaultYunetInputSize = 640;
