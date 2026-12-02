/// The stored processing outcome of one image.
///
/// This is the last persisted result, not whether the image needs a rescan.
sealed class ImageOutcome {
  const ImageOutcome();

  @override
  bool operator ==(Object other);

  @override
  int get hashCode;
}

/// No stored result yet: the image has never been processed successfully.
final class ImageNotProcessed extends ImageOutcome {
  const ImageNotProcessed();

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ImageNotProcessed && runtimeType == other.runtimeType;

  @override
  int get hashCode => 0;
}

/// A stored result exists and the last attempt succeeded.
final class ImageProcessed extends ImageOutcome {
  const ImageProcessed();

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ImageProcessed && runtimeType == other.runtimeType;

  @override
  int get hashCode => 0;
}

/// The last attempt failed. Any previous result is kept in the database.
final class ImageFailed extends ImageOutcome {
  const ImageFailed(this.message);

  final String message;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ImageFailed && runtimeType == other.runtimeType && message == other.message;

  @override
  int get hashCode => message.hashCode;
}
