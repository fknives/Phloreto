import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'actions/face_actions.dart';
import 'actions/grouping_actions.dart';
import 'actions/image_actions.dart';
import 'actions/maintenance_actions.dart';
import 'actions/person_actions.dart';
import 'actions/save_image_actions.dart';
import 'actions/settings_actions.dart';
import 'actions/vector_index_initializer.dart';
import 'clock.dart';
import 'constants.dart';
import 'models/models.dart';
import 'storage.dart';
import 'storage_db.dart';
import 'storage_exception.dart';
import 'vector/vector_index_store.dart';

/// The worker-side Drift database behind [Storage].
///
/// This class owns the connection, schema version, migrations, action mixins and the derived vector index store.
/// It runs inside the storage worker isolate.
/// Use [Storage.open] from application code. Construct it directly only for local tests or a custom worker.
class StorageDatabase extends StorageDatabaseBase
    with
        SettingsActions,
        VectorIndexInitializer,
        FaceActions,
        PersonActions,
        GroupingActions,
        ImageActions,
        SaveImageActions,
        MaintenanceActions
    implements StorageData {
  StorageDatabase(super.e, {super.clock, required super.vectorIndexStore});
  bool _closed = false;

  @override
  int get schemaVersion => storageSchemaVersion;

  @override
  Future<SettingsChange> updateSettings({
    PipelineIdentity? pipeline,
    RecognitionSettings? recognition,
    String? clusterAlgorithm,
  }) async {
    final previousPipeline = settings.pipeline;
    final change = await super.updateSettings(
      pipeline: pipeline,
      recognition: recognition,
      clusterAlgorithm: clusterAlgorithm,
    );
    if (change.pipelineChanged && settings.pipeline != previousPipeline) {
      await vectorIndexStore.invalidate();
    }
    return change;
  }

  @override
  Future<void> markScanComplete() async {
    await super.markScanComplete();
    await _saveVectorIndexBestEffort();
    await _reclaimSpaceBestEffort();
  }

  @override
  Future<void> recluster() async {
    await super.recluster();
    await _reclaimSpaceBestEffort();
  }

  /// Flushes/truncates the WAL and compacts the database when enough free pages accumulated to justify a VACUUM.
  ///
  /// Best effort: a busy reader or a full disk must not fail the scan/grouping operation that just completed.
  Future<void> _reclaimSpaceBestEffort() async {
    try {
      await customStatement('PRAGMA wal_checkpoint(TRUNCATE)');

      final pageCount = await _pragmaInt('page_count');
      final pageSize = await _pragmaInt('page_size');
      final freePages = await _pragmaInt('freelist_count');
      final databaseBytes = pageCount * pageSize;
      final freeBytes = freePages * pageSize;

      if (databaseBytes > 0 && freeBytes > 8 * 1024 * 1024 && freeBytes > databaseBytes * 0.15) {
        await customStatement('VACUUM');
        await customStatement('PRAGMA wal_checkpoint(TRUNCATE)');
      }

      await customStatement('PRAGMA optimize');
    } catch (_) {
      // Reclaiming space is maintenance, not correctness.
    }
  }

  Future<int> _pragmaInt(String name) async {
    final row = await customSelect('PRAGMA $name').getSingle();
    if (row.data.values.isEmpty) return 0;
    final value = row.data.values.first;
    return value is int ? value : 0;
  }

  @override
  Future<StorageStats> stats() async {
    final faceCountExpr = faces.id.count();
    final faceRow = await (selectOnly(faces)..addColumns([faceCountExpr])).getSingle();
    final faceCount = faceRow.read(faceCountExpr) ?? 0;

    final personCountExpr = persons.id.count();
    final personRow = await (selectOnly(persons)..addColumns([personCountExpr])).getSingle();
    final personCount = personRow.read(personCountExpr) ?? 0;

    final namedCountExpr = persons.id.count();
    final namedRow =
        await (selectOnly(persons)
              ..addColumns([namedCountExpr])
              ..where(persons.name.isNotNull()))
            .getSingle();
    final namedPersonCount = namedRow.read(namedCountExpr) ?? 0;

    final directory = vectorIndexStore.dataDirectory;
    final databaseBytes = directory.isEmpty ? 0 : _fileSize(p.join(directory, databaseFileName));
    final walBytes = directory.isEmpty
        ? 0
        : _fileSize(p.join(directory, '$databaseFileName-wal')) + _fileSize(p.join(directory, '$databaseFileName-shm'));
    final indexBytes = directory.isEmpty ? 0 : _fileSize(p.join(directory, vectorIndexFileName));

    return StorageStats(
      faceCount: faceCount,
      personCount: personCount,
      namedPersonCount: namedPersonCount,
      databaseBytes: databaseBytes,
      walBytes: walBytes,
      indexBytes: indexBytes,
    );
  }

  @override
  Future<void> invalidateVectorIndex() => vectorIndexStore.invalidate();

  static int _fileSize(String path) {
    try {
      final file = File(path);
      return file.existsSync() ? file.lengthSync() : 0;
    } catch (_) {
      return 0;
    }
  }

  /// Persists the derived index once a scan is committed.
  ///
  /// Best effort: SQLite can rebuild the index on the next open.
  Future<void> _saveVectorIndexBestEffort() async {
    try {
      await vectorIndexStore.save();
    } catch (_) {
      // Best effort: the next open rebuilds from SQLite.
    }
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      // Future schema migrations go here. Each step must be explicit; never silently ignore an upgrade.
      throw StorageException('No migration from schema $from to $to.Add it to StorageDatabase.migration.onUpgrade.');
    },
  );

  /// Creates the actual database for `<folder>/.phloreto/phloreto.db`.
  ///
  /// Prefer [Storage.open], which also initializes the settings facade.
  static StorageDatabase open({required String folderPath, Clock clock = const SystemClock()}) {
    final dataDirectory = p.join(folderPath, storageDirectoryName);
    Directory(dataDirectory).createSync(recursive: true);

    final databaseFile = File(p.join(dataDirectory, databaseFileName));
    return StorageDatabase(
      NativeDatabase(databaseFile, setup: (db) => _setupConnection(db, dataDirectory: dataDirectory)),
      vectorIndexStore: VectorIndexStore(dataDirectory: dataDirectory),
      clock: clock,
    );
  }

  /// Flushes WAL state and closes the connection. Safe to call once.
  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _saveVectorIndexBestEffort();
    await vectorIndexStore.close();
    try {
      await customStatement('PRAGMA wal_checkpoint(TRUNCATE)');
    } catch (_) {
      // Best effort.
    }
    try {
      await customStatement('PRAGMA optimize');
    } catch (_) {
      // Best effort.
    }
    await super.close();
  }

  static void _setupConnection(sqlite.Database db, {String? dataDirectory}) {
    db.execute('PRAGMA foreign_keys = ON');
    db.execute('PRAGMA busy_timeout = 5000');
    db.execute('PRAGMA synchronous = NORMAL');
    db.execute('PRAGMA temp_store = MEMORY');
    db.execute('PRAGMA journal_mode = WAL');
    db.execute('PRAGMA journal_size_limit = 4194304');
    _checkApplicationId(db);

    final version = db.select('PRAGMA user_version').first['user_version'] as int;
    if (version > storageSchemaVersion) {
      throw StorageSchemaTooNewException(
        'The storage was created by a newer Phloreto version (schema $version, this build supports $storageSchemaVersion).',
      );
    }
    if (dataDirectory != null && version > 0 && version < storageSchemaVersion) {
      _backup(db, dataDirectory: dataDirectory, from: version, to: storageSchemaVersion);
    }
  }

  static void _checkApplicationId(sqlite.Database db) {
    final applicationId = db.select('PRAGMA application_id').first['application_id'] as int? ?? 0;
    if (applicationId == phloretoApplicationId) return;

    if (applicationId != 0) {
      throw NotAPhloretoStorageException(
        'This database belongs to another application '
        '(application_id=$applicationId).',
      );
    }

    final existingTables = db.select(
      "SELECT name FROM sqlite_master "
      "WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
    );
    if (existingTables.isNotEmpty) {
      throw const NotAPhloretoStorageException(
        'The database already contains tables but is not marked as '
        'Phloreto storage.',
      );
    }

    db.execute('PRAGMA application_id = $phloretoApplicationId');
  }

  static void _backup(sqlite.Database db, {required String dataDirectory, required int from, required int to}) {
    final backupDirectory = Directory(p.join(dataDirectory, 'backups'));
    backupDirectory.createSync(recursive: true);

    final stamp = DateTime.now().toUtc().toIso8601String().replaceAll(RegExp(r'[^0-9A-Za-z]'), '');
    final file = File(p.join(backupDirectory.path, 'phloreto-before-v$from-to-v$to-$stamp.db'));
    final escaped = file.path.replaceAll("'", "''");
    db.execute("VACUUM INTO '$escaped'");

    try {
      final files = backupDirectory.listSync().whereType<File>().where((file) => file.path.endsWith('.db')).toList()
        ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      for (final file in files.skip(3)) {
        file.deleteSync();
      }
    } catch (_) {
      // Backup pruning must never turn a successful open into a failure.
    }
  }
}
