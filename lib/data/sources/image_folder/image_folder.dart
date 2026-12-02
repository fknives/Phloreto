/// The result of walking a folder: every supported image, sorted by path.
class ImageFolder {
  const ImageFolder({
    required this.rootPath,
    required this.recursive,
    required this.files,
    required this.unreadableDirectories,
    required this.elapsed,
  });

  final String rootPath;
  final bool recursive;
  final List<ImageFile> files;

  /// Subdirectories that could not be listed.
  /// They are skipped instead of aborting the walk, so one protected system folder cannot hide the rest.
  final List<String> unreadableDirectories;

  final Duration elapsed;
}

/// One supported image file found inside a folder.
///
/// The walk stats each file so storage can tell whether it changed since the last scan.
/// Only paths and file metadata are kept.
class ImageFile {
  const ImageFile({
    required this.absolutePath,
    required this.relativePath,
    required this.name,
    required this.subdirectory,
    required this.sizeBytes,
    required this.mtimeMs,
  });

  /// Path usable by `File` / `Image.file`.
  final String absolutePath;

  /// Path relative to the selected folder, always with `/` separators, e.g. `sub/one.jpg`.
  final String relativePath;

  /// File name including the extension, e.g. `one.jpg`.
  final String name;

  /// Folder of this file relative to the root, `''` for the root itself.
  final String subdirectory;

  /// File size at walk time.
  final int sizeBytes;

  /// Last modification time at walk time, in Unix epoch milliseconds.
  final int mtimeMs;

  @override
  String toString() => 'ImageFile($relativePath)';
}
