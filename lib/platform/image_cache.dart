import 'package:flutter/painting.dart';

/// Decoded-image cache budget for the desktop app.
const int imageCacheMaxBytes = 256 << 20;

/// Applies the app's decoded-image cache limits.
void configureImageCache() {
  PaintingBinding.instance.imageCache.maximumSizeBytes = imageCacheMaxBytes;
}

/// Drops decoded image data when a library is closed.
///
/// `clear()` removes cached and pending images.
/// `clearLiveImages()` releases images still kept alive by listeners so the next folder starts clean.
void clearImageCaches() {
  PaintingBinding.instance.imageCache
    ..clear()
    ..clearLiveImages();
}
