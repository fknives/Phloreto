import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:phloreto_face_detection/face_detection.dart';

import 'support.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late Directory temp;

  setUp(() async {
    temp = await createTempDirectory();
  });

  group('scanning', () {
    late FaceDetector detector;

    setUp(() {
      detector = createDetector();
    });

    testWidgets('Given the sample image When the worker scans it Then one item reports an embedded face', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final image = await writeSample(temp);

        final events = await detector.processFiles([image.path]).events.toList();

        final item = events.whereType<ItemScanned>().single;
        expect(item.error, isNull);
        expect(item.faces, isNotEmpty);
        expect(item.imageWidth, 1829);
        expect(item.imageHeight, 1236);
        for (final face in item.faces) {
          expect(face.embedding, hasLength(sfaceEmbeddingSize));
          expect(norm(face.embedding), closeTo(1, 1e-4));
        }

        final finished = events.whereType<ScanFinished>().single;
        expect(finished.successes, 1);
        expect(finished.failures, 0);
      });
    });

    testWidgets('Given a bad file before a good one When scanned Then the bad item fails and the scan continues', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final bad = File('${temp.path}/bad.jpg');
        await bad.writeAsString('not an image');
        final good = await writeSample(temp, name: 'good.jpg');

        final events = await detector.processFiles([bad.path, good.path]).events.toList();

        final items = events.whereType<ItemScanned>().toList();
        expect(items, hasLength(2));
        expect(items[0].error?.code, FaceProcessingErrorCode.imageDecode);
        expect(items[1].error, isNull);
        expect(items[1].faces, isNotEmpty);

        final finished = events.whereType<ScanFinished>().single;
        expect(finished.successes, 1);
        expect(finished.failures, 1);
      });
    });

    testWidgets('Given two scans queued on one worker When both drain Then each reports its own result', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final image = await writeSample(temp);

        final scans = await Future.wait([
          detector.processFiles([image.path]).events.toList(),
          detector.processFiles([image.path]).events.toList(),
        ]);

        for (final events in scans) {
          final item = events.whereType<ItemScanned>().single;
          expect(item.error, isNull);
          expect(item.faces, isNotEmpty);

          final finished = events.whereType<ScanFinished>().single;
          expect(finished.successes, 1);
        }
      });
    });
  });

  group('NMS', () {
    testWidgets('Given overlapping low-confidence detections When NMS is strict Then fewer faces are kept', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final image = await writeSample(temp);

        Future<List<DetectedFace>> detect(double nmsThreshold) async {
          final detector = FaceDetector(options: FaceDetectorOptions(minScore: 0.1, nmsThreshold: nmsThreshold));
          try {
            final events = await detector.processFiles([image.path]).events.toList();
            return events.whereType<ItemScanned>().single.faces;
          } finally {
            await detector.dispose();
          }
        }

        final strict = await detect(0.4);
        final loose = await detect(0.9);

        expect(strict, isNotEmpty);
        expect(strict.length, lessThan(loose.length));
        for (var i = 0; i < strict.length; i++) {
          for (var j = i + 1; j < strict.length; j++) {
            expect(intersectionOverUnion(strict[i].box, strict[j].box), lessThanOrEqualTo(0.4 + 1e-9));
          }
        }
      });
    });
  });

  group('cancellation', () {
    testWidgets('Given a running batch When cancelled after the first item Then the scan stops early', (tester) async {
      await tester.runAsync(() async {
        final paths = <String>[];
        for (var i = 0; i < 10; i++) {
          final file = await writeSample(temp, name: 'image_$i.jpg');
          paths.add(file.path);
        }

        final detector = createDetector();
        final scan = detector.processFiles(paths);
        final events = <ScanEvent>[];
        await for (final event in scan.events) {
          events.add(event);
          if (event is ItemScanned) {
            await detector.cancelScan(scan.id);
          }
        }

        final cancelled = events.whereType<ScanCancelled>().single;
        expect(cancelled.successes, lessThan(10));
      });
    });
  });

  group('model loading', () {
    testWidgets('Given invalid model bytes When scanned Then a modelLoad failure is reported', (tester) async {
      await tester.runAsync(() async {
        final detector = createDetector(
          modelProvider: () async =>
              FaceModel(detector: Uint8List.fromList([1, 2, 3]), recognizer: Uint8List.fromList([1, 2, 3])),
        );

        final events = await detector.processFiles(const []).events.toList();

        final failed = events.whereType<ScanFailed>().single;
        expect(failed.error.code, FaceProcessingErrorCode.modelLoad);
      });
    });
  });
}
