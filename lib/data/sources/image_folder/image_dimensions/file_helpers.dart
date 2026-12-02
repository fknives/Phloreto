import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:image_size_getter/file_input.dart';
import 'package:image_size_getter/image_size_getter.dart';

import 'model.dart';

abstract class FileHelpers {
  static Map<String, ImageDimensions> readAll(List<String> paths, int prefixBytes) {
    final result = <String, ImageDimensions>{};
    for (final path in paths) {
      final dimensions = FileHelpers.readFile(path, prefixBytes: prefixBytes);
      if (dimensions != null) result[path] = dimensions;
    }
    return result;
  }

  static Map<String, ImageDimensions> readAllWithProgress({
    required List<String> paths,
    required int prefixBytes,
    required int progressStep,
    required void Function({required int done, required int total}) onProgress,
  }) {
    final dimensionsByPath = <String, ImageDimensions>{};
    final total = paths.length;
    final step = max(1, progressStep);

    for (var index = 0; index < total; index++) {
      final path = paths[index];
      final dimensions = FileHelpers.readFile(path, prefixBytes: prefixBytes);
      if (dimensions != null) dimensionsByPath[path] = dimensions;

      final done = index + 1;
      if (done % step == 0 || done == total) {
        onProgress(done: done, total: total);
      }
    }
    return dimensionsByPath;
  }

  /// Reads one file synchronously. Exposed for tests; call [read] in app code.
  static ImageDimensions? readFile(String path, {required int prefixBytes}) {
    final file = File(path);
    try {
      final prefix = _readPrefix(file, prefixBytes);
      if (prefix == null) return null;

      final fromPrefix = _readSize(MemoryInput(prefix));
      if (fromPrefix != null) return fromPrefix;

      // An unusually large EXIF/XMP/thumbnail block can push the JPEG frame header past the prefix.
      // Fall back to range reads instead of loading the whole file into memory.
      return _readSize(FileInput(file));
    } catch (_) {
      return null;
    }
  }

  static Uint8List? _readPrefix(File file, int maxBytes) {
    RandomAccessFile? handle;
    try {
      handle = file.openSync();
      final length = handle.lengthSync();
      if (length == 0) return null;
      return handle.readSync(min(length, maxBytes));
    } on FileSystemException {
      return null;
    } finally {
      try {
        handle?.closeSync();
      } on FileSystemException {
        // Closing a read-only handle failing does not affect the result.
      }
    }
  }

  static ImageDimensions? _readSize(ImageInput input) {
    try {
      final size = ImageSizeGetter.getSizeResult(input).size;
      if (size.width <= 0 || size.height <= 0) return null;

      return size.needRotate
          ? ImageDimensions(width: size.height, height: size.width)
          : ImageDimensions(width: size.width, height: size.height);
    } catch (_) {
      return null;
    }
  }
}
