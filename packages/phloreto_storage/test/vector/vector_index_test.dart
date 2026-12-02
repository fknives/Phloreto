import 'dart:io';
import 'dart:typed_data';

import 'package:logging/logging.dart';
import 'package:phloreto_storage/src/constants.dart';
import 'package:phloreto_storage/src/vector/vector_index.dart';
import 'package:test/test.dart';

void main() {
  late Directory directory;
  final indexes = <VectorIndex>[];

  setUp(() {
    directory = Directory.systemTemp.createTempSync('phloreto_vector_index_');
  });

  tearDown(() {
    for (final index in indexes) {
      index.close();
    }
    indexes.clear();
    if (directory.existsSync()) directory.deleteSync(recursive: true);
  });

  VectorIndex createIndex({int dimensions = 3, String identity = 'test', int maxElements = vectorIndexSlotHeadroom}) {
    final index = VectorIndex(
      options: VectorIndexOptions(dimensions: dimensions, identity: identity),
      maxElements: maxElements,
    );
    indexes.add(index);
    return index;
  }

  test('Given indexed vectors When searched Then the nearest are returned in similarity order', () {
    final index = createIndex();
    index.add(1, Float32List.fromList([1, 0, 0]));
    index.add(2, Float32List.fromList([0.8, 0.6, 0]));
    index.add(3, Float32List.fromList([0, 1, 0]));

    final results = index.search(Float32List.fromList([1, 0, 0]), 3);

    expect(results.map((result) => result.id), [1, 2, 3]);
    expect(results.first.similarity, closeTo(1.0, 1e-6));
    expect(results[1].similarity, closeTo(0.8, 1e-6));
  });

  test('Given excluded ids and removed faces When searched Then they are hidden', () {
    final index = createIndex();
    index.add(1, Float32List.fromList([1, 0, 0]));
    index.add(2, Float32List.fromList([0.8, 0.6, 0]));
    index.add(3, Float32List.fromList([0, 1, 0]));

    expect(index.search(Float32List.fromList([1, 0, 0]), 2, exclude: {1}).map((result) => result.id), [2, 3]);

    index.remove(1);
    expect(index.contains(1), isFalse);
    expect(index.liveCount, 2);
    expect(index.search(Float32List.fromList([1, 0, 0]), 3).map((result) => result.id), isNot(contains(1)));
  });

  test('Given a full index When faces are added Then capacity grows', () {
    final index = createIndex(maxElements: 2);
    for (var id = 1; id <= 5; id++) {
      index.add(id, Float32List.fromList([1, id.toDouble(), 0]));
    }

    expect(index.liveCount, 5);
    expect(index.capacity, greaterThanOrEqualTo(5));
    expect(index.search(Float32List.fromList([1, 5, 0]), 1).single.id, 5);
  });

  test('Given tombstoned slots When a face is added Then a slot is reused before growing', () {
    final index = createIndex(maxElements: 2);
    index.add(1, Float32List.fromList([1, 0, 0]));
    index.add(2, Float32List.fromList([0, 1, 0]));
    expect(index.capacity, 2);

    index.remove(1);
    index.add(3, Float32List.fromList([0, 0, 1]));

    expect(index.liveCount, 2);
    expect(index.capacity, 2);
    expect(index.contains(1), isFalse);
  });

  test('Given a removed face When it is updated Then it does not come back', () {
    final index = createIndex();
    index.add(1, Float32List.fromList([1, 0, 0]));
    index.add(2, Float32List.fromList([0, 1, 0]));
    index.add(3, Float32List.fromList([0, 0, 1]));

    index.remove(1);
    index.add(2, Float32List.fromList([0, 1, 0])); // update while a tombstone exists
    index.remove(2);

    expect(index.contains(2), isFalse);
    expect(index.search(Float32List.fromList([0, 1, 0]), 3).map((result) => result.id), isNot(contains(2)));
  });

  test('Given an index When written and read Then it is preserved in the file', () async {
    final index = createIndex(identity: 'pipeline-v1');
    index.add(10, Float32List.fromList([1, 0, 0]));
    index.add(20, Float32List.fromList([0.8, 0.6, 0]));
    index.add(30, Float32List.fromList([0, 0, 1]));
    index.remove(30);

    final file = File('${directory.path}/faces.hnsw');
    await index.save(file);

    final loaded = await VectorIndex.load(
      file,
      identity: 'pipeline-v1',
      dimensions: 3,
      expectedCount: 2,
      expectedMaxFaceId: 20,
    );
    indexes.add(loaded);

    expect(loaded.liveCount, 2);
    expect(loaded.contains(10), isTrue);
    expect(loaded.contains(30), isFalse);
    expect(loaded.search(Float32List.fromList([1, 0, 0]), 2).map((result) => result.id), [10, 20]);
  });

  test('Given an empty index When saved Then the persisted file is removed', () async {
    final index = createIndex();
    final file = File('${directory.path}/faces.hnsw');
    await file.writeAsBytes([1, 2, 3]);

    await index.save(file);

    expect(await file.exists(), isFalse);
  });

  test('Given stale, foreign or corrupt files When loaded Then they are rejected', () async {
    final index = createIndex(identity: 'pipeline-v1');
    index.add(1, Float32List.fromList([1, 0, 0]));

    final file = File('${directory.path}/faces.hnsw');
    await index.save(file);

    await expectLater(
      VectorIndex.load(file, identity: 'pipeline-v1', dimensions: 3, expectedCount: 2, expectedMaxFaceId: 1),
      throwsFormatException,
    );
    await expectLater(
      VectorIndex.load(file, identity: 'pipeline-v2', dimensions: 3, expectedCount: 1, expectedMaxFaceId: 1),
      throwsFormatException,
    );
    await expectLater(
      VectorIndex.load(file, identity: 'pipeline-v1', dimensions: 4, expectedCount: 1, expectedMaxFaceId: 1),
      throwsFormatException,
    );
    await expectLater(
      VectorIndex.load(file, identity: 'pipeline-v1', dimensions: 3, expectedCount: 1, expectedMaxFaceId: 2),
      throwsFormatException,
    );

    await file.writeAsBytes([0, 1, 2, 3]);
    await expectLater(
      VectorIndex.load(file, identity: 'pipeline-v1', dimensions: 3, expectedCount: 1, expectedMaxFaceId: 1),
      throwsFormatException,
    );
  });

  test('Given a vector from another dimension When added Then it is rejected', () {
    final index = createIndex();

    expect(() => index.add(1, Float32List.fromList([1, 0])), throwsArgumentError);
    expect(() => index.search(Float32List.fromList([1, 0]), 1), throwsArgumentError);

    // A rejected vector is a caller mistake, not a native failure: the index must stay usable.
    index.add(1, Float32List.fromList([1, 0, 0]));
    expect(index.liveCount, 1);
  });

  test('Given a native insert failure When it happens Then the index is invalidated', () {
    final index = createIndex();
    final nonFinite = Float32List.fromList([double.nan, 0, 0]);

    expect(() => index.add(1, nonFinite), throwsA(anything));
    expect(() => index.add(2, Float32List.fromList([1, 0, 0])), throwsStateError);
    expect(index.liveCount, 0);
  });

  test('Given out-of-range tuning options When constructed Then they are clamped', () {
    final index = VectorIndex(
      options: VectorIndexOptions(identity: 'test', dimensions: 3, connectivity: 0, efConstruction: 0, efSearch: 0),
    );
    indexes.add(index);

    expect(index.connectivity, 2);
    expect(index.efConstruction, 1);
    expect(index.efSearch, 1);
  });

  test('Given an out-of-range tuning option When clamped Then a warning is logged', () {
    final records = <LogRecord>[];
    final subscription = Logger.root.onRecord.listen(records.add);
    addTearDown(subscription.cancel);

    final index = VectorIndex(options: VectorIndexOptions(identity: 'test', dimensions: 3, connectivity: 0));
    indexes.add(index);

    expect(records.single.level, Level.WARNING);
    expect(records.single.loggerName, 'VectorIndexOptions');
    expect(records.single.message, 'connectivity 0 is outside 2..10000; using 2.');
  });

  test('Given a non-positive dimension When constructed Then it is rejected', () {
    expect(() => VectorIndexOptions(dimensions: 0, identity: 'test'), throwsArgumentError);
  });

  test('Given persisted parameters outside the hnswlib range When loaded Then they are rejected', () async {
    final index = createIndex(identity: 'pipeline-v1');
    index.add(1, Float32List.fromList([1, 0, 0]));

    final file = File('${directory.path}/faces.hnsw');
    await index.save(file);

    final bytes = await file.readAsBytes();
    final corrupted = Uint8List.fromList(bytes);
    // connectivity sits after magic, version, dimensions, count, element count and the int64 max face id.
    ByteData.sublistView(corrupted).setInt32(4 + 4 + 4 + 4 + 4 + 8, 50000, Endian.little);
    await file.writeAsBytes(corrupted);

    await expectLater(
      VectorIndex.load(file, identity: 'pipeline-v1', dimensions: 3, expectedCount: 1, expectedMaxFaceId: 1),
      throwsFormatException,
    );
  });
}
