import 'stored_image.dart';

/// Cheap file identity used to decide whether an image needs inference.
class ImageStamp {
  const ImageStamp({required this.relativePath, required this.sizeBytes, required this.mtimeMs});

  final String relativePath;
  final int sizeBytes;
  final int mtimeMs;
}

/// The result of comparing a folder manifest with stored images.
class ScanPlan {
  const ScanPlan({required this.pathsToScan, required this.images, required this.missingImageIds});

  /// Images that need detection/embedding,
  /// either because they are new, changed, errored, reappeared, or because the whole pipeline generation changed.
  final List<String> pathsToScan;

  /// Every stored row whose file is in the manifest, including rows that still need inference.
  /// Those rows keep their last known dimensions and faces.
  final List<StoredImage> images;

  /// Existing rows whose files were not present in the manifest.
  final List<int> missingImageIds;

  @override
  String toString() =>
      'ScanPlan(scan: ${pathsToScan.length}, images: ${images.length}, '
      'missing: ${missingImageIds.length})';
}
