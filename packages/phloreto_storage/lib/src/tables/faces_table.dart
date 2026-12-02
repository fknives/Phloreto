import 'package:drift/drift.dart';

import 'images_table.dart';
import 'persons_table.dart';

@DataClassName('FaceRow')
@TableIndex(name: 'faces_image_idx', columns: {#imageId})
@TableIndex(name: 'faces_person_idx', columns: {#personId})
class Faces extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get imageId => integer().references(Images, #id, onDelete: KeyAction.cascade)();

  RealColumn get x1 => real()();

  RealColumn get y1 => real()();

  RealColumn get x2 => real()();

  RealColumn get y2 => real()();

  RealColumn get score => real()();

  BlobColumn get embedding =>
      blob().customConstraint('NOT NULL CHECK (length(embedding) > 0 AND length(embedding) % 4 = 0)')();

  IntColumn get personId => integer().nullable().references(Persons, #id, onDelete: KeyAction.setNull)();

  IntColumn get createdAt => integer()();

  IntColumn get updatedAt => integer()();

  @override
  List<String> get customConstraints => const ['CHECK (score >= 0.0 AND score <= 1.0)', 'CHECK (x2 > x1 AND y2 > y1)'];
}
