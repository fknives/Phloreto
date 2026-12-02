import 'package:drift/drift.dart';
import 'package:phloreto_storage/src/vector/vector_index_store.dart';

import 'clock.dart';
import 'tables/tables.dart';

part 'storage_db.g.dart';

/// Generated Drift base shared by the action mixins.
///
/// The public implementation is [StorageDatabase] in `storage_database.dart`.
@DriftDatabase(tables: [SettingsTable, Images, Persons, Faces])
abstract class StorageDatabaseBase extends _$StorageDatabaseBase {
  StorageDatabaseBase(super.e, {this.clock = const SystemClock(), required this.vectorIndexStore});

  final Clock clock;
  final VectorIndexStore vectorIndexStore;
}
