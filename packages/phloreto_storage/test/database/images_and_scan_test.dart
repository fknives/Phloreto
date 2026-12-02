import 'dart:typed_data';

import 'package:phloreto_storage/phloreto_storage.dart';
import 'package:phloreto_storage/src/embedding_codec.dart';
import 'package:test/test.dart';

import '../helpers.dart';

void main() {
  configureSqliteForTests();

  group('images, faces and scan planning', () {
    test('Given detected faces When an image is saved Then the stored embeddings match the input', () async {
      final database = await openTestStorage();
      addTearDown(database.close);

      final vector = Float32List.fromList(<double>[0.1, -0.2, 0.3, 0.4]).asUnmodifiableView();
      final image = await database.saveImageResult(
        relativePath: 'sub/one.jpg',
        width: 640,
        height: 480,
        sizeBytes: 1234,
        mtimeMs: 5678,
        detectedFaces: [
          NewFace.fromVector(box: const BoxOnImage(x1: 1, y1: 2, x2: 11, y2: 22), score: 0.95, vector: vector),
          newFace(axis: 1, x1: 30, y1: 30, x2: 40, y2: 40),
        ],
      );

      expect(image.relativePath, 'sub/one.jpg');
      expect(image.faceCount, 2);
      expect(image.isProcessed, isTrue);

      final faces = await database.watchFacesForImage(image.relativePath).first;
      expect(faces, hasLength(2));

      final rows = await database.faceRowsForImageId(image.id);
      final embeddings = [for (final row in rows) decodeEmbedding(row.embedding)];
      expect(embeddings.first[0], closeTo(vector[0], 1e-6));
      expect(embeddings.first[1], closeTo(vector[1], 1e-6));
      expect(embeddings.first[2], closeTo(vector[2], 1e-6));
      expect(embeddings.first[3], closeTo(vector[3], 1e-6));
      expect(embeddings[1][1], 1.0);
    });

    test(
      'Given a stored manifest When planScan runs Then it skips unchanged and detects changed, new and missing files',
      () async {
        final database = await openTestStorage();
        addTearDown(database.close);

        await database.saveImageResult(
          relativePath: 'a.jpg',
          width: 100,
          height: 100,
          sizeBytes: 100,
          mtimeMs: 1000,
          detectedFaces: [newFace()],
        );

        final unchanged = await database.planScan([stampFor('a.jpg')]);
        expect(unchanged.pathsToScan, isEmpty);
        expect(unchanged.images.single.relativePath, 'a.jpg');
        expect(unchanged.missingImageIds, isEmpty);

        final changed = await database.planScan([stampFor('a.jpg', size: 101)]);
        expect(changed.pathsToScan, ['a.jpg']);

        final withNewFile = await database.planScan([stampFor('a.jpg'), stampFor('b.jpg')]);
        expect(withNewFile.pathsToScan, ['b.jpg']);
        expect(withNewFile.images.single.relativePath, 'a.jpg');

        final missing = await database.planScan(<ImageStamp>[]);
        expect(missing.missingImageIds, hasLength(1));
        expect((await database.imageByRelativePath('a.jpg'))!.isMissing, isTrue);
      },
    );

    test('Given a partial scan When planScan runs again Then only the remaining files are returned', () async {
      final database = await openTestStorage();
      addTearDown(database.close);

      await database.saveImageResult(
        relativePath: 'a.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [newFace()],
      );

      final plan = await database.planScan([stampFor('a.jpg'), stampFor('b.jpg')]);
      expect(plan.pathsToScan, ['b.jpg']);
      expect(plan.images.map((image) => image.relativePath), ['a.jpg']);
    });

    test('Given a stored image When an error is recorded Then the previous faces remain', () async {
      final database = await openTestStorage();
      addTearDown(database.close);

      await database.saveImageResult(
        relativePath: 'a.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: [newFace()],
      );
      final updated = await database.saveImageResult(
        relativePath: 'a.jpg',
        width: 100,
        height: 100,
        sizeBytes: 100,
        mtimeMs: 1000,
        detectedFaces: const [],
        error: 'decode failed',
      );

      expect(updated.error, 'decode failed');
      expect(await database.watchFacesForImage('a.jpg').first, hasLength(1));
    });
  });
}
