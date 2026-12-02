import 'dart:io';
import 'dart:typed_data';

import 'package:phloreto_storage/src/vector/vector_index_envelope.dart';
import 'package:phloreto_storage/src/vector/vector_index_options.dart';
import 'package:test/test.dart';

void main() {
  late Directory directory;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('phloreto_envelope_');
  });

  tearDown(() {
    if (directory.existsSync()) directory.deleteSync(recursive: true);
  });

  Future<File> writeEnvelope() async {
    final file = File('${directory.path}/faces.hnsw');
    final sink = await file.open(mode: FileMode.write);
    try {
      await VectorIndexEnvelope.writeTo(
        sink,
        ids: [2, 5],
        checkpoint: Uint8List(0),
        options: VectorIndexOptions(identity: 'pipeline-v1', dimensions: 4),
        elementCount: 7,
      );
    } finally {
      await sink.close();
    }
    return file;
  }

  Future<void> readEnvelope(
    File file, {
    String identity = 'pipeline-v1',
    int expectedCount = 2,
    int expectedMaxFaceId = 5,
  }) async {
    final reader = await file.open();
    try {
      await VectorIndexEnvelope.read(
        reader,
        identity: identity,
        dimensions: 4,
        expectedCount: expectedCount,
        expectedMaxFaceId: expectedMaxFaceId,
      );
    } finally {
      await reader.close();
    }
  }

  test('Given an envelope When written and read Then the header, id table and checkpoint are preserved', () async {
    final file = await writeEnvelope();
    final reader = await file.open();
    try {
      final envelope = await VectorIndexEnvelope.read(
        reader,
        identity: 'pipeline-v1',
        dimensions: 4,
        expectedCount: 2,
        expectedMaxFaceId: 5,
      );

      expect(envelope.count, 2);
      expect(envelope.elementCount, 7);
      expect(envelope.maxFaceId, 5);
      expect(await envelope.readIds(reader), {2, 5});
      expect(await envelope.readCheckpoint(reader), isEmpty);

      final options = envelope.options(identity: 'pipeline-v1', dimensions: 4);
      expect(options.connectivity, 16);
      expect(options.efConstruction, 200);
      expect(options.efSearch, 64);
    } finally {
      await reader.close();
    }
  });

  test('Given a stale face set When the envelope is read Then it is rejected', () async {
    final file = await writeEnvelope();

    await expectLater(readEnvelope(file, expectedCount: 3), throwsFormatException);
    await expectLater(readEnvelope(file, expectedMaxFaceId: 6), throwsFormatException);
  });

  test('Given a foreign pipeline When the envelope is read Then it is rejected', () async {
    final file = await writeEnvelope();

    await expectLater(readEnvelope(file, identity: 'other-pipeline'), throwsFormatException);
  });

  test('Given trailing bytes When the envelope is read Then it is rejected', () async {
    final file = await writeEnvelope();
    await file.writeAsString('x', mode: FileMode.append);

    final reader = await file.open();
    try {
      final envelope = await VectorIndexEnvelope.read(
        reader,
        identity: 'pipeline-v1',
        dimensions: 4,
        expectedCount: 2,
        expectedMaxFaceId: 5,
      );
      await envelope.readIds(reader);

      await expectLater(envelope.readCheckpoint(reader), throwsFormatException);
    } finally {
      await reader.close();
    }
  });
}
