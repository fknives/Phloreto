import 'dart:io';
import 'dart:isolate';

import 'package:phloreto/domain/domain.dart';

import 'image_folder.dart';
import 'image_folder_exception.dart';

/// Walks a folder and returns its manifest.
typedef FolderWalker = Future<ImageFolder> Function(String folderPath, {bool recursive});

/// The filesystem data source for one selected folder.
///
/// The only place that reads the folder tree.
/// It turns filesystem errors into [FolderFailure].
class ImageFolderSource {
  ImageFolderSource({FolderWalker walker = _scanImageFolderInBackground, this.recursive = true}) : _walker = walker;

  final FolderWalker _walker;
  final bool recursive;

  Future<AppResult<ImageFolder>> read(String folderPath) async {
    try {
      return Ok(await _walker(folderPath, recursive: recursive));
    } on FolderReadException catch (error, stackTrace) {
      return Err(FolderFailure(error.reason, cause: error, stackTrace: stackTrace));
    } catch (error, stackTrace) {
      return Err(FolderFailure(AppFailureReason.couldNotReadFolder, cause: error, stackTrace: stackTrace));
    }
  }

  /// Walks [rootPath] on a short-lived isolate and returns the manifest.
  ///
  /// Creating the closure here keeps the captured state to [rootPath] and [recursive].
  static Future<ImageFolder> _scanImageFolderInBackground(String rootPath, {bool recursive = true}) {
    return Isolate.run(() => _scanImageFolder(rootPath, recursive: recursive));
  }

  /// Walks [rootPath] and returns every supported image, skipping junk/hidden folders (ex. .git).
  static Future<ImageFolder> _scanImageFolder(String rootPath, {bool recursive = true}) async {
    final watch = Stopwatch()..start();
    final root = Directory(rootPath);

    if (!await root.exists()) {
      throw FolderReadException(rootPath, AppFailureReason.folderDoesNotExist);
    }

    final normalizedRoot = _withTrailingSlash(_normalizePath(rootPath));
    final files = <ImageFile>[];
    final unreadable = <String>[];
    final pending = <Directory>[root];

    while (pending.isNotEmpty) {
      final directory = pending.removeLast();
      final isRoot = directory.path == root.path;

      final List<FileSystemEntity> entities;
      try {
        entities = await directory.list(followLinks: false).toList();
      } on FileSystemException {
        if (isRoot) {
          throw FolderReadException(rootPath, AppFailureReason.couldNotReadFolder);
        }
        unreadable.add(directory.path);
        continue;
      }

      for (final entity in entities) {
        final name = _baseName(entity.path);

        if (entity is File) {
          if (isSupportedImageFile(name)) {
            final image = await _imageFile(entity, normalizedRoot);
            if (image != null) files.add(image);
          }
          continue;
        }
        if (entity is Directory && recursive && _shouldDescend(name)) {
          pending.add(entity);
        }
      }
    }

    files.sort((a, b) {
      final caseInsensitive = a.relativePath.toLowerCase().compareTo(b.relativePath.toLowerCase());
      return caseInsensitive != 0 ? caseInsensitive : a.relativePath.compareTo(b.relativePath);
    });
    unreadable.sort();
    watch.stop();

    return ImageFolder(
      rootPath: rootPath,
      recursive: recursive,
      files: files,
      unreadableDirectories: unreadable,
      elapsed: watch.elapsed,
    );
  }

  static String _withTrailingSlash(String path) => path.endsWith('/') ? path : '$path/';

  static String _normalizePath(String path) => path.replaceAll(r'\', '/');

  static String _baseName(String path) {
    final normalized = _normalizePath(path);
    final separator = normalized.lastIndexOf('/');
    return separator < 0 ? normalized : normalized.substring(separator + 1);
  }

  /// File extensions the detector can decode.
  static const Set<String> _supportedImageExtensions = {'.jpg', '.jpeg', '.png', '.webp'};

  /// True for files the detector can decode. Hidden files are skipped.
  static bool isSupportedImageFile(String name) {
    if (name.startsWith('.')) return false;
    final dot = name.lastIndexOf('.');
    if (dot <= 0) return false;
    return _supportedImageExtensions.contains(name.substring(dot).toLowerCase());
  }

  static Future<ImageFile?> _imageFile(File file, String normalizedRoot) async {
    final FileStat stat;
    try {
      stat = await file.stat();
    } on FileSystemException {
      // The file may have disappeared between listing and stat.
      // Skip it; the next walk will pick it up if it is still there.
      return null;
    }

    final normalized = _normalizePath(file.path);
    final relativePath = normalized.startsWith(normalizedRoot)
        ? normalized.substring(normalizedRoot.length)
        : _baseName(normalized);
    final separator = relativePath.lastIndexOf('/');

    return ImageFile(
      absolutePath: file.path,
      relativePath: relativePath,
      name: separator < 0 ? relativePath : relativePath.substring(separator + 1),
      subdirectory: separator < 0 ? '' : relativePath.substring(0, separator),
      sizeBytes: stat.size,
      mtimeMs: stat.modified.millisecondsSinceEpoch,
    );
  }

  /// Directory names that never contain user photos and would only slow a walk down.
  /// Matched lower-case.
  static const Set<String> _ignoredDirectoryNames = {
    '.phloreto',
    '.git',
    '.hg',
    '.svn',
    'node_modules',
    '@eadir',
    '#recycle',
    r'$recycle.bin',
    'system volume information',
    'lost+found',
  };

  static bool _shouldDescend(String name) {
    if (name.startsWith('.')) return false;
    return !_ignoredDirectoryNames.contains(name.toLowerCase());
  }
}
