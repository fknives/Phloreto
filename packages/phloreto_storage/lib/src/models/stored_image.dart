/// One row of `images`.
class StoredImage {
  const StoredImage({
    required this.id,
    required this.relativePath,
    required this.width,
    required this.height,
    required this.sizeBytes,
    required this.mtimeMs,
    required this.lastSeenAt,
    required this.faceCount,
    this.processedAt,
    this.missingAt,
    this.error,
  });

  final int id;
  final String relativePath;
  final int width;
  final int height;
  final int sizeBytes;
  final int mtimeMs;
  final int lastSeenAt;
  final int faceCount;
  final int? processedAt;
  final int? missingAt;
  final String? error;

  bool get isMissing => missingAt != null;

  bool get isProcessed => processedAt != null && error == null && missingAt == null;

  /// This row after a manifest reconciliation saw the file at [timestampMs].
  ///
  /// The row is no longer missing; all other stored data is unchanged.
  StoredImage markSeen(int timestampMs) {
    return StoredImage(
      id: id,
      relativePath: relativePath,
      width: width,
      height: height,
      sizeBytes: sizeBytes,
      mtimeMs: mtimeMs,
      lastSeenAt: timestampMs,
      faceCount: faceCount,
      processedAt: processedAt,
      error: error,
    );
  }

  @override
  String toString() => 'StoredImage($relativePath, ${width}x$height, faces: $faceCount)';
}
