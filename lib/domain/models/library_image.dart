import 'image_outcome.dart';

/// One image file in the selected library.
///
/// Paths are relative to the selected folder and use `/` separators.
/// The UI resolves them to absolute paths through its `ImageResolver`.
class LibraryImage {
  const LibraryImage({
    required this.relativePath,
    required this.name,
    required this.subdirectory,
    required this.sizeBytes,
    required this.mtimeMs,
    this.width = 0,
    this.height = 0,
    this.faceCount = 0,
    this.outcome = const ImageNotProcessed(),
  });

  final String relativePath;
  final String name;
  final String subdirectory;
  final int sizeBytes;
  final int mtimeMs;
  final int width;
  final int height;
  final int faceCount;

  /// The last stored processing result.
  final ImageOutcome outcome;

  bool get isProcessed => outcome is ImageProcessed;
  bool get hasDimensions => width > 0 && height > 0;
  double get aspectRatio => hasDimensions ? width / height : 1;
  double get mtimeSeconds => mtimeMs / 1000;

  LibraryImage copyWith({
    String? relativePath,
    String? name,
    String? subdirectory,
    int? sizeBytes,
    int? mtimeMs,
    int? width,
    int? height,
    int? faceCount,
    ImageOutcome? outcome,
  }) {
    return LibraryImage(
      relativePath: relativePath ?? this.relativePath,
      name: name ?? this.name,
      subdirectory: subdirectory ?? this.subdirectory,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      mtimeMs: mtimeMs ?? this.mtimeMs,
      width: width ?? this.width,
      height: height ?? this.height,
      faceCount: faceCount ?? this.faceCount,
      outcome: outcome ?? this.outcome,
    );
  }

  @override
  String toString() =>
      'LibraryImage($relativePath, ($subdirectory/$name), size: $sizeBytes, time: $mtimeMs, ${width}x$height, faces: $faceCount, $outcome)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LibraryImage &&
          runtimeType == other.runtimeType &&
          relativePath == other.relativePath &&
          name == other.name &&
          subdirectory == other.subdirectory &&
          sizeBytes == other.sizeBytes &&
          mtimeMs == other.mtimeMs &&
          width == other.width &&
          height == other.height &&
          faceCount == other.faceCount &&
          outcome == other.outcome;

  @override
  int get hashCode =>
      Object.hash(relativePath, name, subdirectory, sizeBytes, mtimeMs, width, height, faceCount, outcome);
}
