import 'package:drift/drift.dart';

@DataClassName('SettingsRow')
class SettingsTable extends Table {
  @override
  String get tableName => 'settings';

  IntColumn get id => integer()();

  TextColumn get detectorModel => text()();

  TextColumn get detectorVersion => text()();

  TextColumn get recognizerModel => text()();

  TextColumn get recognizerVersion => text()();

  IntColumn get embeddingDim => integer()();

  TextColumn get embeddingDtype => text().withDefault(const Constant('float32'))();

  IntColumn get alignVersion => integer()();

  TextColumn get clusterAlgorithm => text()();

  RealColumn get minScore => real()();

  RealColumn get nmsThreshold => real()();

  RealColumn get maxDistance => real()();

  IntColumn get minFaces => integer()();

  IntColumn get createdAt => integer()();

  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
    'CHECK (id = 1)',
    'CHECK (embedding_dim > 0)',
    'CHECK (min_score >= 0.0 AND min_score <= 1.0)',
    'CHECK (nms_threshold >= 0.0 AND nms_threshold <= 1.0)',
    'CHECK (max_distance >= 0.0 AND max_distance <= 2.0)',
    'CHECK (min_faces >= 1)',
  ];
}
