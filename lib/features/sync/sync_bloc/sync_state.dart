import 'package:phloreto/domain/domain.dart';

/// User-facing success notices produced by the sync flow.
enum SyncNotice {
  detectionSettingsApplied,
  groupingSettingsApplied,
  settingsUnchanged,
  vectorIndexCleared,
  databaseDeleted,
}

class SyncState {
  const SyncState({
    this.snapshot,
    this.storage,
    this.config = RecognitionConfig.defaults,
    this.draft = RecognitionConfig.defaults,
    this.loading = true,
    this.failure,
    this.applying = false,
    this.invalidatingIndex = false,
    this.deleting = false,
    this.confirmDelete = false,
    this.databaseDeleted = false,
    this.closing = false,
    this.syncing = false,
    this.notice,
  });

  final LibrarySnapshot? snapshot;
  final StorageSummary? storage;
  final RecognitionConfig config;
  final RecognitionConfig draft;
  final bool loading;
  final AppFailure? failure;
  final bool applying;
  final bool invalidatingIndex;
  final bool deleting;
  final bool confirmDelete;
  final bool databaseDeleted;
  final bool closing;
  final bool syncing;
  final SyncNotice? notice;

  bool get busy => loading || applying || invalidatingIndex || deleting || closing;

  bool get isDirty => draft != config;

  bool get detectionDirty => draft.minScore != config.minScore || draft.nmsThreshold != config.nmsThreshold;

  bool get clusterDirty => draft.maxDistance != config.maxDistance || draft.minFaces != config.minFaces;

  SyncState copyWith({
    LibrarySnapshot? snapshot,
    StorageSummary? storage,
    RecognitionConfig? config,
    RecognitionConfig? draft,
    bool? loading,
    AppFailure? failure,
    bool clearFailure = false,
    bool? applying,
    bool? invalidatingIndex,
    bool? deleting,
    bool? confirmDelete,
    bool? databaseDeleted,
    bool? closing,
    SyncNotice? notice,
    bool? syncing,
    bool clearNotice = false,
  }) {
    return SyncState(
      snapshot: snapshot ?? this.snapshot,
      storage: storage ?? this.storage,
      config: config ?? this.config,
      draft: draft ?? this.draft,
      loading: loading ?? this.loading,
      failure: clearFailure ? null : (failure ?? this.failure),
      applying: applying ?? this.applying,
      invalidatingIndex: invalidatingIndex ?? this.invalidatingIndex,
      deleting: deleting ?? this.deleting,
      confirmDelete: confirmDelete ?? this.confirmDelete,
      databaseDeleted: databaseDeleted ?? this.databaseDeleted,
      closing: closing ?? this.closing,
      syncing: syncing ?? this.syncing,
      notice: clearNotice ? null : (notice ?? this.notice),
    );
  }
}
