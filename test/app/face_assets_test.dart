import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_face_detection/face_detection.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Given the app bundle When loaded Then the face model assets are present', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);

    expect(manifest.listAssets(), containsAll([yunetAsset, sfaceAsset]));
  });
}
