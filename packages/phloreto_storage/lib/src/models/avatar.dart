import 'box_on_image.dart';

/// A face selected as a person's avatar.
///
/// The avatar face belongs to an image,
/// so this carries the image path, source dimensions and box needed to render or crop it.
class Avatar {
  const Avatar({
    required this.faceId,
    required this.imageRelativePath,
    required this.box,
    required this.imageWidth,
    required this.imageHeight,
  });

  final int faceId;
  final String imageRelativePath;
  final BoxOnImage box;
  final int imageWidth;
  final int imageHeight;

  @override
  String toString() => 'Avatar(face: $faceId, image: $imageRelativePath)';
}
