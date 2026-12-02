import 'image_box.dart';
import 'library_image.dart';
import 'person_summary.dart';

class FaceDetails {
  const FaceDetails({
    required this.id,
    required this.imageRelativePath,
    required this.box,
    required this.score,
    this.person,
  });

  final int id;
  final String imageRelativePath;
  final ImageBox box;
  final double score;
  final PersonSummary? person;

  bool get isAssigned => person != null;

  FaceDetails copyWith({PersonSummary? person}) {
    return FaceDetails(
      id: id,
      imageRelativePath: imageRelativePath,
      box: box,
      score: score,
      person: person ?? this.person,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FaceDetails &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          imageRelativePath == other.imageRelativePath &&
          box == other.box &&
          score == other.score &&
          person == other.person;

  @override
  int get hashCode => Object.hash(id, imageRelativePath, box, score, person);

  @override
  String toString() {
    return 'FaceDetails{id: $id, imageRelativePath: $imageRelativePath, box: $box, score: $score, person: $person}';
  }
}

/// The static part of the viewer state: image metadata and scoped neighbours.
class ImageDetails {
  const ImageDetails({required this.image, this.previousPath, this.nextPath});

  final LibraryImage image;

  /// Manifest neighbours for the viewer, in the selected scope order.
  final String? previousPath;
  final String? nextPath;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ImageDetails &&
          runtimeType == other.runtimeType &&
          image == other.image &&
          previousPath == other.previousPath &&
          nextPath == other.nextPath;

  @override
  int get hashCode => Object.hash(image, previousPath, nextPath);

  @override
  String toString() {
    return 'ImageDetails{image: $image, previousPath: $previousPath, nextPath: $nextPath}';
  }
}
