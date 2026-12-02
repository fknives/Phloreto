import 'library_image.dart';

/// Order of an image sequence shown by a gallery or viewer.
enum ImageOrder { name, newest, oldest }

extension ImageOrderSort on ImageOrder {
  /// Returns a new list sorted with stable, deterministic tie-breakers.
  ///
  /// The SQL implementation must use the same comparisons:
  /// - name: lower(relativePath), then relativePath
  /// - newest: mtime descending, then relativePath
  /// - oldest: mtime ascending, then relativePath
  List<LibraryImage> sort(Iterable<LibraryImage> images) {
    final sorted = images.toList()..sort(compare);
    return sorted;
  }

  int compare(LibraryImage a, LibraryImage b) {
    return switch (this) {
      ImageOrder.name => _byPath(a, b),
      ImageOrder.newest => _byTime(a, b, newest: true),
      ImageOrder.oldest => _byTime(a, b, newest: false),
    };
  }

  static int _byTime(LibraryImage a, LibraryImage b, {required bool newest}) {
    final byTime = newest ? b.mtimeMs.compareTo(a.mtimeMs) : a.mtimeMs.compareTo(b.mtimeMs);
    return byTime != 0 ? byTime : _byPath(a, b);
  }

  static int _byPath(LibraryImage a, LibraryImage b) {
    final byName = a.relativePath.toLowerCase().compareTo(b.relativePath.toLowerCase());
    return byName != 0 ? byName : a.relativePath.compareTo(b.relativePath);
  }
}
