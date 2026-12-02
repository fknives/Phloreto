import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_storage/phloreto_storage.dart' as storage;

import '../mappers.dart';
import '../sources/sources.dart';

/// [ImageRepository] backed by the shared storage connection.
class ImageRepositoryImpl implements ImageRepository {
  ImageRepositoryImpl(this._session);

  final LibrarySession _session;

  @override
  Stream<AppResult<List<FaceDetails>>> watchFaces(String relativePath) {
    return _session.watchWithStorage(
      ImageFailure(AppFailureReason.noLibraryOpen),
      (error, stackTrace) => ImageFailure(AppFailureReason.readFaces, cause: error, stackTrace: stackTrace),
      (database) => database.watchFacesForImage(relativePath).map((faces) => _toDomain(faces, relativePath)),
    );
  }

  static List<FaceDetails> _toDomain(List<storage.StoredFace> faces, String relativePath) => [
    for (final face in faces) face.toDomain(relativePath),
  ];
}
