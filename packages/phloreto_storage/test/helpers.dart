import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:phloreto_storage/phloreto_storage.dart';
import 'package:phloreto_storage/src/clock.dart';
import 'package:phloreto_storage/src/constants.dart';
import 'package:phloreto_storage/src/storage_database.dart';
import 'package:phloreto_storage/src/vector/vector_index_store.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

/// Keeps the test output clean when several in-memory databases are opened.
void configureSqliteForTests() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
}

class TestClock implements Clock {
  TestClock(this.value);

  int value;

  @override
  int nowMillis() => value;

  void advance(Duration duration) {
    value += duration.inMilliseconds;
  }
}

void _setupTestDatabase(sqlite.Database db) {
  db.execute('PRAGMA foreign_keys = ON');
  db.execute('PRAGMA busy_timeout = 5000');
  db.execute('PRAGMA synchronous = NORMAL');
  db.execute('PRAGMA temp_store = MEMORY');
  db.execute('PRAGMA application_id = $phloretoApplicationId');
}

const PipelineIdentity testPipeline = PipelineIdentity(
  detectorModel: 'yunet_2023mar',
  detectorVersion: 'test-1',
  recognizerModel: 'sface_2021dec',
  recognizerVersion: 'test-1',
  embeddingDim: 4,
  alignVersion: 1,
);

/// Explicit recognition settings for storage tests.
///
/// Storage no longer owns product defaults; callers must supply the values.
RecognitionSettings testRecognition({
  double minScore = 0.7,
  double nmsThreshold = 0.4,
  double maxDistance = 0.5,
  int minFaces = 3,
}) {
  return RecognitionSettings(
    minScore: minScore,
    nmsThreshold: nmsThreshold,
    maxDistance: maxDistance,
    minFaces: minFaces,
  );
}

Future<StorageDatabase> openTestStorage({
  RecognitionSettings? recognition,
  String clusterAlgorithm = defaultClusterAlgorithm,
  Clock? clock,
}) async {
  final database = StorageDatabase(
    NativeDatabase.memory(setup: _setupTestDatabase),
    clock: clock ?? TestClock(1700000000000),
    vectorIndexStore: VectorIndexStore(dataDirectory: ''),
  );
  try {
    await database.initialize(
      pipeline: testPipeline,
      recognition: recognition ?? testRecognition(),
      clusterAlgorithm: clusterAlgorithm,
    );
    return database;
  } catch (_) {
    await database.close();
    rethrow;
  }
}

NewFace newFace({int axis = 0, double x1 = 0, double y1 = 0, double x2 = 10, double y2 = 10, double score = 0.9}) {
  final vector = Float32List(4);
  vector[axis % vector.length] = 1;
  return NewFace.fromVector(
    box: BoxOnImage(x1: x1, y1: y1, x2: x2, y2: y2),
    score: score,
    vector: vector,
  );
}

/// A face whose four-value embedding is [values].
NewFace vectorFace(
  List<double> values, {
  double x1 = 0,
  double y1 = 0,
  double x2 = 10,
  double y2 = 10,
  double score = 0.9,
}) {
  final vector = Float32List(4);
  for (var i = 0; i < values.length && i < vector.length; i++) {
    vector[i] = values[i];
  }
  return NewFace.fromVector(
    box: BoxOnImage(x1: x1, y1: y1, x2: x2, y2: y2),
    score: score,
    vector: vector,
  );
}

ImageStamp stampFor(String path, {int size = 100, int mtime = 1000}) {
  return ImageStamp(relativePath: path, sizeBytes: size, mtimeMs: mtime);
}
