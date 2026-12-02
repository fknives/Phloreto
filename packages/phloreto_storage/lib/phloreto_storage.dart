/// SQLite storage for Phloreto.
///
/// The package uses Drift for its schema, generated queries, transactions and grouping.
///
/// `Storage` is the public entry point.
/// It runs the database in a dedicated worker isolate and exposes only model-level requests.
library;

export 'src/constants.dart' show storageDirectoryName, databaseFileName, vectorIndexFileName;
export 'src/models/models.dart';
export 'src/storage.dart' show Storage, StorageAdmin, StorageData;
export 'src/storage_exception.dart';
