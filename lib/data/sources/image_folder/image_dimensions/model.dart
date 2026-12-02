/// One image's display dimensions, in the same orientation Flutter renders it.
class ImageDimensions {
  const ImageDimensions({required this.width, required this.height});

  final int width;
  final int height;

  bool get isValid => width > 0 && height > 0;

  @override
  bool operator ==(Object other) {
    return other is ImageDimensions && other.width == width && other.height == height;
  }

  @override
  int get hashCode => Object.hash(width, height);

  @override
  String toString() => 'ImageDimensions(${width}x$height)';
}

typedef DimensionsProgressCallback = void Function(int completed, int total);
