import 'package:drift/drift.dart';

@DataClassName('PersonRow')
@TableIndex.sql('CREATE INDEX persons_name_idx ON persons (name) WHERE name IS NOT NULL')
class Persons extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text().nullable()();

  IntColumn get avatarFaceId => integer().nullable()();

  BoolColumn get isPinned => boolean().withDefault(const Constant(false))();

  IntColumn get createdAt => integer()();

  IntColumn get updatedAt => integer()();

  @override
  List<String> get customConstraints => const ['CHECK (name IS NULL OR length(trim(name)) > 0)'];
}
