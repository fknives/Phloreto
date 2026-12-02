import '../failures.dart';
import '../models/image_details.dart';
import '../models/library_image.dart';
import '../repositories/library_repository.dart';
import '../repositories/people_repository.dart';
import '../result.dart';
import 'viewer_scope.dart';

/// Builds the viewer's image details and neighbours for one image scope.
class GetImageDetails {
  const GetImageDetails(this._library, this._people);

  final LibraryRepository _library;
  final PeopleRepository _people;

  Future<AppResult<ImageDetails?>> call(String relativePath, {required ViewerScope scope}) async {
    final sequence = await _sequence(scope, relativePath);
    switch (sequence) {
      case Err():
        return Err(sequence.failure);
      case Ok():
        final image = _imageByPath(sequence.value, relativePath);
        if (image == null) return const Ok(null);

        final neighbours = _neighbours(sequence.value, relativePath);
        return Ok(ImageDetails(image: image, previousPath: neighbours.previous, nextPath: neighbours.next));
    }
  }

  Future<AppResult<List<LibraryImage>>> _sequence(ViewerScope scope, String relativePath) async {
    switch (scope) {
      case LibraryScope():
        return _librarySequence();
      case PersonScope(:final personId, :final order):
        final result = await _people.imageNeighboursFor(personId, relativePath, order: order);
        return switch (result) {
          Ok(:final value) => Ok(value),
          Err(:final failure) => Err(failure),
        };
    }
  }

  AppResult<List<LibraryImage>> _librarySequence() {
    final snapshot = _library.snapshot;
    if (snapshot == null) return Err(ImageFailure(AppFailureReason.noLibraryOpen));
    return Ok(snapshot.images);
  }

  static LibraryImage? _imageByPath(List<LibraryImage> images, String relativePath) {
    for (final image in images) {
      if (image.relativePath == relativePath) return image;
    }
    return null;
  }

  static ({String? previous, String? next}) _neighbours(List<LibraryImage> images, String relativePath) {
    final index = images.indexWhere((image) => image.relativePath == relativePath);
    if (index < 0) return (previous: null, next: null);
    return (previous: _safeGet(images, index - 1)?.relativePath, next: _safeGet(images, index + 1)?.relativePath);
  }

  static T? _safeGet<T>(List<T> values, int index) {
    return index < 0 || index >= values.length ? null : values[index];
  }
}
