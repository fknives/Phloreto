import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:integration_test/integration_test.dart';
import 'package:phloreto_face_detection/face_detection.dart';

import 'support.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('lifecycle', () {
    testWidgets('Given a disposed detector When detect runs Then it reports a detection failure', (tester) async {
      await tester.runAsync(() async {
        final detector = await loadYunetDetector();

        await detector.dispose();

        await expectLater(
          detector.detect(img.Image(width: 10, height: 10)),
          throwsA(
            isA<FaceProcessingException>().having((error) => error.code, 'code', FaceProcessingErrorCode.detection),
          ),
        );
      });
    });
  });
}
