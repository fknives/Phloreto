import 'package:drift/drift.dart';

@DataClassName('ImageRow')
class Images extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get relativePath =>
      text().customConstraint("NOT NULL UNIQUE CHECK (relative_path <> '' AND relative_path NOT LIKE '/%')")();

  IntColumn get width => integer()();

  IntColumn get height => integer()();

  IntColumn get sizeBytes => integer()();

  IntColumn get mtimeMs => integer()();

  IntColumn get processedAt => integer().nullable()();

  IntColumn get lastSeenAt => integer()();

  IntColumn get missingAt => integer().nullable()();

  TextColumn get error => text().nullable()();

  @override
  List<String> get customConstraints => const ['CHECK (width > 0)', 'CHECK (height > 0)', 'CHECK (size_bytes >= 0)'];
}
