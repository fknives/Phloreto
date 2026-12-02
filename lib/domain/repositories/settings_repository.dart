import '../failures.dart';
import '../models/recognition_config.dart';
import '../models/storage_summary.dart';
import '../result.dart';

enum SettingsChange { none, cluster, detection }

typedef SettingsResult<T> = Result<T, SettingsFailure>;

abstract interface class SettingsRepository {
  RecognitionConfig get config;

  Future<SettingsResult<StorageSummary>> stats();

  /// Applies [config] and reports how much data the change affects.
  Future<SettingsResult<SettingsChange>> apply(RecognitionConfig config);

  Future<SettingsResult<void>> invalidateVectorIndex();

  Future<SettingsResult<void>> deleteDatabase();

  Future<SettingsResult<void>> resetFaceData();

  Future<SettingsResult<void>> recluster();
}
