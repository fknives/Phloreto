import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/platform/image_cache.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Given app startup When the image cache is configured Then it uses the larger budget', () {
    configureImageCache();

    expect(PaintingBinding.instance.imageCache.maximumSizeBytes, imageCacheMaxBytes);
  });
}
