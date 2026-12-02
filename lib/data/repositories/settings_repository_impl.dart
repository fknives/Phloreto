import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_storage/phloreto_storage.dart' as storage;

import '../mappers.dart';
import '../sources/library_session.dart';

/// [SettingsRepository] backed by the shared storage connection.
class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._session);

  final LibrarySession _session;

  @override
  RecognitionConfig get config => _session.recognition;

  @override
  Future<SettingsResult<StorageSummary>> stats() {
    return _withStorage(AppFailureReason.readStats, (database) async {
      final stats = await database.stats();
      return StorageSummary(
        faceCount: stats.faceCount,
        personCount: stats.personCount,
        namedPersonCount: stats.namedPersonCount,
        databaseBytes: stats.databaseBytes,
        walBytes: stats.walBytes,
        indexBytes: stats.indexBytes,
      );
    });
  }

  @override
  Future<SettingsResult<SettingsChange>> apply(RecognitionConfig config) {
    return _withStorage(AppFailureReason.updateSettings, (database) async {
      final change = await database.updateSettings(recognition: config.toStorage());
      _session.updateRecognition(database.settings.recognition.toDomain());
      if (change.pipelineChanged) return SettingsChange.detection;
      if (change.clusterChanged) return SettingsChange.cluster;
      return SettingsChange.none;
    });
  }

  @override
  Future<SettingsResult<void>> invalidateVectorIndex() {
    return _withStorage(AppFailureReason.invalidateIndex, (database) => database.invalidateVectorIndex());
  }

  @override
  Future<SettingsResult<void>> deleteDatabase() {
    return _withStorage(AppFailureReason.deleteDatabase, (database) async {
      await database.deleteDatabase();
      _session.updateRecognition(database.settings.recognition.toDomain());
    });
  }

  @override
  Future<SettingsResult<void>> resetFaceData() {
    return _withStorage(AppFailureReason.resetFaceData, (database) => database.resetFaceData());
  }

  @override
  Future<SettingsResult<void>> recluster() {
    return _withStorage(AppFailureReason.recluster, (database) => database.recluster());
  }

  Future<SettingsResult<T>> _withStorage<T>(
    AppFailureReason reason,
    Future<T> Function(storage.Storage database) action,
  ) {
    return _session.withStorage(
      SettingsFailure(AppFailureReason.noLibraryOpen),
      (error, stackTrace) => SettingsFailure(reason, cause: error, stackTrace: stackTrace),
      action,
    );
  }
}
