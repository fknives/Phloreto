import '../image_folder.dart';
import 'image_dimensions_source.dart';
import 'model.dart';

/// Read-through cache around an [ImageDimensionsReader].
///
/// Entries are keyed by path and the file stamp,
/// so an edited file with the same path misses instead of serving stale dimensions.
class CachedImageDimensionsReader implements ImageDimensionsReader {
  CachedImageDimensionsReader(this._reader);

  final ImageDimensionsReader _reader;
  final Map<String, ImageDimensions> _cache = {};

  @override
  Future<Map<String, ImageDimensions>> read(
    Iterable<ImageFile> files, {
    void Function(int completed, int total)? onProgress,
  }) async {
    final result = <String, ImageDimensions>{};
    final misses = <ImageFile>[];

    for (final file in files) {
      final cached = lookup(file);
      if (cached != null) {
        result[file.relativePath] = cached;
      } else {
        misses.add(file);
      }
    }

    if (misses.isNotEmpty) {
      final probed = await _reader.read(misses, onProgress: onProgress);
      for (final file in misses) {
        final dimensions = probed[file.relativePath];
        if (dimensions == null || !dimensions.isValid) continue;
        _cache[_key(file)] = dimensions;
        result[file.relativePath] = dimensions;
      }
    }

    return result;
  }

  /// Returns the cached dimensions for [file], or null when it is not cached.
  ImageDimensions? lookup(ImageFile file) => _cache[_key(file)];

  void clear() => _cache.clear();

  static String _key(ImageFile file) => '${file.absolutePath}\u0000${file.sizeBytes}\u0000${file.mtimeMs}';
}
