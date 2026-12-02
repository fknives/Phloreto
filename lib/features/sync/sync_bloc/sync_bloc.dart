import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/domain/domain.dart';

import 'sync_event.dart';
import 'sync_state.dart';

export 'sync_event.dart';
export 'sync_state.dart';

class SyncBloc extends Bloc<SyncEvent, SyncState> {
  SyncBloc(this._library, this._settings, this._scan, {SyncState? initialState})
    : super(initialState ?? SyncState(snapshot: _library.snapshot)) {
    on<SyncStarted>(_onStarted);
    on<SyncRetryRequested>(_onStarted);
    on<SyncConfigChanged>(_onConfigChanged);
    on<SyncConfigDiscarded>(_onConfigDiscarded);
    on<SyncConfigApplied>(_onConfigApplied);
    on<SyncIndexInvalidationRequested>(_onInvalidateIndex);
    on<SyncDeleteRequested>(_onDeleteRequested);
    on<SyncDeleteCancelled>(_onDeleteCancelled);
    on<SyncDeleteConfirmed>(_onDeleteConfirmed);
    on<SyncCloseFolderRequested>(_onCloseFolder);
    on<SnapshotChanged>(_onSnapshotChanged);
    on<StatsRefreshRequested>(_onStatsRefreshRequested);

    _librarySubscription = _library.updates.listen((snapshot) {
      if (!isClosed) add(SnapshotChanged(snapshot));
    });
    _scanSubscription = _scan.updates.listen((progress) {
      final wasRunning = _scanProgress.isRunning;
      _scanProgress = progress;
      if (wasRunning != progress.isRunning) add(const StatsRefreshRequested());
    });
  }

  final LibraryRepository _library;
  final SettingsRepository _settings;
  final ScanService _scan;
  late final StreamSubscription<LibrarySnapshot?> _librarySubscription;
  late final StreamSubscription<ScanProgress> _scanSubscription;
  ScanProgress _scanProgress = ScanProgress.idle;

  Future<void> _onStarted(SyncEvent event, Emitter<SyncState> emit) async {
    emit(state.copyWith(loading: true, clearFailure: true, clearNotice: true, databaseDeleted: false));
    final stats = await _settings.stats();
    if (isClosed) return;

    stats.fold(
      ok: (storage) => emit(
        state.copyWith(
          snapshot: _library.snapshot,
          storage: storage,
          config: _settings.config,
          draft: _settings.config,
          loading: false,
        ),
      ),
      err: (failure) => emit(state.copyWith(snapshot: _library.snapshot, failure: failure, loading: false)),
    );
  }

  void _onSnapshotChanged(SnapshotChanged event, Emitter<SyncState> emit) {
    if (event.snapshot == null) {
      emit(const SyncState());
      return;
    }
    emit(state.copyWith(snapshot: event.snapshot));
  }

  void _onConfigChanged(SyncConfigChanged event, Emitter<SyncState> emit) {
    if (state.busy) return;
    emit(
      state.copyWith(
        draft: state.draft.copyWith(
          minScore: event.minScore,
          nmsThreshold: event.nmsThreshold,
          maxDistance: event.maxDistance,
          minFaces: event.minFaces,
        ),
        clearNotice: true,
      ),
    );
  }

  void _onConfigDiscarded(SyncConfigDiscarded event, Emitter<SyncState> emit) {
    if (state.busy) return;
    emit(state.copyWith(draft: state.config, clearNotice: true));
  }

  Future<void> _onConfigApplied(SyncConfigApplied event, Emitter<SyncState> emit) async {
    if (state.busy || !state.isDirty || _scanProgress.isRunning) return;

    final draft = state.draft;
    emit(state.copyWith(applying: true, clearFailure: true, clearNotice: true));

    final applied = await _settings.apply(draft);
    if (isClosed) return;
    if (applied.isErr) {
      emit(state.copyWith(applying: false, failure: applied.failureOrNull));
      return;
    }

    final change = applied.valueOrNull ?? SettingsChange.none;
    if (change == SettingsChange.detection) {
      final reset = await _settings.resetFaceData();
      if (isClosed) return;
      if (reset.isErr) {
        emit(
          state.copyWith(
            applying: false,
            config: _settings.config,
            draft: _settings.config,
            failure: reset.failureOrNull,
          ),
        );
        return;
      }

      final started = await _scan.start();
      if (isClosed) return;
      if (started.isErr) {
        await _library.refresh();
        if (isClosed) return;
        emit(
          state.copyWith(
            applying: false,
            config: _settings.config,
            draft: _settings.config,
            failure: started.failureOrNull,
          ),
        );
        return;
      }
    } else if (change == SettingsChange.cluster) {
      final reclustered = await _settings.recluster();
      if (isClosed) return;
      if (reclustered.isErr) {
        emit(
          state.copyWith(
            applying: false,
            config: _settings.config,
            draft: _settings.config,
            failure: reclustered.failureOrNull,
          ),
        );
        return;
      }
    }

    final stats = await _settings.stats();
    if (isClosed) return;
    emit(
      state.copyWith(
        applying: false,
        storage: stats.valueOrNull ?? state.storage,
        config: _settings.config,
        draft: _settings.config,
        notice: switch (change) {
          SettingsChange.detection => SyncNotice.detectionSettingsApplied,
          SettingsChange.cluster => SyncNotice.groupingSettingsApplied,
          SettingsChange.none => SyncNotice.settingsUnchanged,
        },
      ),
    );
  }

  Future<void> _onInvalidateIndex(SyncIndexInvalidationRequested event, Emitter<SyncState> emit) async {
    if (state.busy || _scanProgress.isRunning) return;
    emit(state.copyWith(invalidatingIndex: true, clearFailure: true, clearNotice: true));

    final result = await _settings.invalidateVectorIndex();
    if (isClosed) return;
    if (result.isErr) {
      emit(state.copyWith(invalidatingIndex: false, failure: result.failureOrNull));
      return;
    }

    final stats = await _settings.stats();
    if (isClosed) return;
    emit(
      state.copyWith(
        invalidatingIndex: false,
        storage: stats.valueOrNull ?? state.storage,
        notice: SyncNotice.vectorIndexCleared,
      ),
    );
  }

  void _onDeleteRequested(SyncDeleteRequested event, Emitter<SyncState> emit) {
    if (state.busy || state.loading) return;
    emit(state.copyWith(confirmDelete: true, clearFailure: true, clearNotice: true));
  }

  void _onDeleteCancelled(SyncDeleteCancelled event, Emitter<SyncState> emit) {
    emit(state.copyWith(confirmDelete: false));
  }

  Future<void> _onDeleteConfirmed(SyncDeleteConfirmed event, Emitter<SyncState> emit) async {
    if (state.busy) return;

    emit(state.copyWith(confirmDelete: false, deleting: true, clearFailure: true, clearNotice: true));
    try {
      await _scan.cancelAndWait();
    } catch (error, stackTrace) {
      emit(
        state.copyWith(
          deleting: false,
          failure: ScanFailure(AppFailureReason.couldNotStopSyncBeforeDelete, cause: error, stackTrace: stackTrace),
        ),
      );
      return;
    }
    if (isClosed) return;

    final deleted = await _settings.deleteDatabase();
    if (isClosed) return;
    if (deleted.isErr) {
      emit(state.copyWith(deleting: false, failure: deleted.failureOrNull));
      return;
    }

    await _library.refresh();
    if (isClosed) return;
    final stats = await _settings.stats();
    if (isClosed) return;
    emit(
      state.copyWith(
        deleting: false,
        config: _settings.config,
        draft: _settings.config,
        storage: stats.valueOrNull ?? state.storage,
        databaseDeleted: true,
        notice: SyncNotice.databaseDeleted,
      ),
    );
  }

  Future<void> _onCloseFolder(SyncCloseFolderRequested event, Emitter<SyncState> emit) async {
    if (state.busy) return;

    emit(state.copyWith(closing: true, clearFailure: true, clearNotice: true));
    try {
      await _scan.cancelAndWait();
    } catch (error, stackTrace) {
      emit(
        state.copyWith(
          closing: false,
          failure: ScanFailure(AppFailureReason.couldNotStopSyncBeforeClose, cause: error, stackTrace: stackTrace),
        ),
      );
      return;
    }
    if (isClosed) return;

    final result = await _library.close();
    if (isClosed) return;
    result.fold(
      ok: (_) {}, // LibraryCubit observes the repository update and returns to the picker.
      err: (failure) => emit(state.copyWith(closing: false, failure: failure)),
    );
  }

  Future<void> _onStatsRefreshRequested(StatsRefreshRequested event, Emitter<SyncState> emit) async {
    final stats = await _settings.stats();
    if (isClosed) return;
    final value = stats.valueOrNull;
    if (value != null) emit(state.copyWith(storage: value, snapshot: _library.snapshot, syncing: _scanProgress.isRunning));
  }

  @override
  Future<void> close() async {
    await _librarySubscription.cancel();
    await _scanSubscription.cancel();
    return super.close();
  }
}
