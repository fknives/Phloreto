import 'package:flutter/widgets.dart';

/// Resolves a library-relative path to an image provider.
///
/// The app uses a file-backed resolver. Widgetbook and widget tests use an asset-backed one.
/// Keeping this out of the screen widgets is what lets the catalog show realistic images without touching the filesystem.
abstract interface class ImageResolver {
  ImageProvider resolve(String relativePath);
}
