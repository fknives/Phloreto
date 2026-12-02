import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:phloreto_face_detection/face_detection.dart';

import 'support.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('recognize', () {
    testWidgets('Given an aligned crop When recognised Then it produces a unit-length embedding', (tester) async {
      await tester.runAsync(() async {
        final image = await loadSampleImage();
        final detector = await loadYunetDetector();
        addTearDown(detector.dispose);
        final recognizer = await loadFaceRecognizer();
        addTearDown(recognizer.dispose);

        final crop = await firstAlignedCrop(detector, image);
        final embedding = await recognizer.recognize(crop);

        expect(embedding, hasLength(sfaceEmbeddingSize));
        expect(norm(embedding), closeTo(1, 1e-4));
      });
    });

    testWidgets('Given the same crop When recognised twice Then the embeddings match', (tester) async {
      await tester.runAsync(() async {
        final image = await loadSampleImage();
        final detector = await loadYunetDetector();
        addTearDown(detector.dispose);
        final recognizer = await loadFaceRecognizer();
        addTearDown(recognizer.dispose);

        final crop = await firstAlignedCrop(detector, image);
        final first = await recognizer.recognize(crop);
        final second = await recognizer.recognize(crop);

        expect(second, hasLength(first.length));
        for (var i = 0; i < first.length; i++) {
          expect(second[i], closeTo(first[i], 1e-4));
        }
      });
    });
  });

  group('lifecycle', () {
    testWidgets('Given a loaded recogniser When disposed twice Then both calls complete', (tester) async {
      await tester.runAsync(() async {
        final recognizer = await loadFaceRecognizer();
        await recognizer.dispose();
        await recognizer.dispose();
      });
    });
  });
}
