/// Internal errors for a face that cannot produce an embedding.
///
/// These never reach callers: the worker skips the face and keeps the rest of the image.
sealed class FaceNotEmbeddableException implements Exception {
  const FaceNotEmbeddableException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}

/// The detected landmarks could not be aligned to the face template.
final class FaceAlignmentException extends FaceNotEmbeddableException {
  const FaceAlignmentException(super.message, {super.cause});
}

/// The recognizer could not produce a usable embedding for a face.
final class FaceEmbeddingException extends FaceNotEmbeddableException {
  const FaceEmbeddingException(super.message, {super.cause});
}
