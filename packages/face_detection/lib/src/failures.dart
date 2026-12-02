/// A failure that callers can handle.
final class FaceProcessingException implements Exception {
  const FaceProcessingException(this.message, {required this.code, this.cause});

  /// Human-readable description of what went wrong.
  final String message;

  /// Identifies the kind of failure.
  final FaceProcessingErrorCode code;

  /// The underlying error when this exception wraps another failure.
  final Object? cause;

  @override
  String toString() => message;
}

/// Identifies the kind of public [FaceProcessingException].
enum FaceProcessingErrorCode { disposed, modelLoad, imageDecode, detection, unexpected }
