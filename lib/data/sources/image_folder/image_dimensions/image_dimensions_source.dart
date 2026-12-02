import 'dart:async';
import 'dart:isolate';

import '../image_folder.dart';
import 'file_helpers.dart';
import 'isolate_helper.dart';
import 'model.dart';

/// Reads image dimensions from file metadata without decoding pixel data.
class ImageDimensionsReader {
  const ImageDimensionsReader({int prefixBytes = defaultPrefixBytes, int progressStep = defaultProgressStep})
    : _prefixBytes = prefixBytes,
      _progressStep = progressStep;

  /// Enough for PNG/WebP headers and almost every JPEG SOF/EXIF block.
  static const int defaultPrefixBytes = 128 * 1024;

  /// How often the isolate reports completed files.
  static const int defaultProgressStep = 10;

  /// How many bytes are read from the start of each file.
  final int _prefixBytes;

  /// How many files are read between progress messages.
  final int _progressStep;

  /// Reads [files] on a short-lived isolate.
  ///
  /// Missing, unreadable and malformed files are omitted from the result.
  Future<Map<String, ImageDimensions>> read(Iterable<ImageFile> files, {DimensionsProgressCallback? onProgress}) async {
    final list = files.toList(growable: false);
    if (list.isEmpty) return const {};

    final paths = [for (final file in list) file.absolutePath];
    final byPath = await _readInBackground(
      paths,
      prefixBytes: _prefixBytes,
      progressStep: _progressStep,
      onProgress: onProgress,
    );

    final result = <String, ImageDimensions>{};
    for (final file in list) {
      final dimensions = byPath[file.absolutePath];
      if (dimensions != null) result[file.relativePath] = dimensions;
    }
    return result;
  }

  static Future<Map<String, ImageDimensions>> _readInBackground(
    List<String> paths, {
    required int prefixBytes,
    required int progressStep,
    required DimensionsProgressCallback? onProgress,
  }) {
    if (onProgress == null) {
      return Isolate.run(() => FileHelpers.readAll(paths, prefixBytes));
    }
    return IsolateHelper.runReadAllWithProgress(
      paths,
      prefixBytes: prefixBytes,
      progressStep: progressStep,
      onProgress: onProgress,
    );
  }
}
