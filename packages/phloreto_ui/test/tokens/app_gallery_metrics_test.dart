import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

void main() {
  test('Given decode widths When the gallery quantizes them Then they map into buckets', () {
    expect(AppGalleryMetrics.cacheWidth(396, 1), 512);
    expect(AppGalleryMetrics.cacheWidth(409, 1), 512);
    expect(AppGalleryMetrics.cacheWidth(0, 1), AppGalleryMetrics.cacheMin);
  });

  test('Given a compact portrait tile When it is sized Then its height is capped by the viewport', () {
    expect(
      AppGalleryMetrics.tileHeight(cellWidth: 688, aspectRatio: 0.666, compact: true, viewportHeight: 480),
      closeTo(432, 0.5),
    );
  });
}
