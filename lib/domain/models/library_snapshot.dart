import 'image_outcome.dart';
import 'library_image.dart';

/// A folder after walking and joining the manifest with the stored library.
class LibrarySnapshot {
  const LibrarySnapshot({
    required this.folderPath,
    required this.images,
    required this.unreadableDirectories,
    required this.missingCount,
    required this.pendingScanPaths,
  });

  final String folderPath;
  final List<LibraryImage> images;

  final List<String> unreadableDirectories;

  /// Stored image rows whose files were not present in the folder manifest.
  final int missingCount;

  /// Images that need inference as of the last open/refresh.
  ///
  /// Stored-row changes arrive through the watcher and update [images].
  /// re-planning needs the manifest and stored stamps, so this list only changes when the library is loaded or refreshed.
  final List<String> pendingScanPaths;

  int get imageCount => images.length;
  int get processedCount => images.where((image) => image.outcome is ImageProcessed).length;
  int get failedCount => images.where((image) => image.outcome is ImageFailed).length;
  int get pendingCount => images.where((image) => image.outcome is ImageNotProcessed).length;

  LibraryImage? imageByPath(String relativePath) {
    for (final image in images) {
      if (image.relativePath == relativePath) return image;
    }
    return null;
  }

  LibrarySnapshot copyWith({
    String? folderPath,
    List<LibraryImage>? images,
    List<String>? unreadableDirectories,
    int? missingCount,
    List<String>? pendingScanPaths,
  }) {
    return LibrarySnapshot(
      folderPath: folderPath ?? this.folderPath,
      images: images ?? this.images,
      unreadableDirectories: unreadableDirectories ?? this.unreadableDirectories,
      missingCount: missingCount ?? this.missingCount,
      pendingScanPaths: pendingScanPaths ?? this.pendingScanPaths,
    );
  }
}
