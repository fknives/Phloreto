import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/domain/domain.dart';

import '../../platform/folder_picker.dart';
import '../../platform/image_cache.dart';

/// UI status and commands for the library.
class LibraryCubit extends Cubit<LibraryState> {
  LibraryCubit(this._repository, this._picker) : super(const LibraryState()) {
    _repositorySubscription = _repository.updates.listen(_onSnapshot);
  }

  final LibraryRepository _repository;
  final FolderPicker _picker;
  late final StreamSubscription<LibrarySnapshot?> _repositorySubscription;

  void _onSnapshot(LibrarySnapshot? snapshot) {
    if (isClosed) return;
    if (snapshot == null) {
      clearImageCaches();
      emit(const LibraryState());
      return;
    }
    emit(
      state.copyWith(
        snapshot: snapshot,
        status: LibraryStatus.ready,
        clearFailure: true,
        clearPendingPath: true,
        clearOpenProgress: true,
      ),
    );
  }

  /// Shows the native picker, then opens the chosen folder.
  Future<void> pick({String? confirmButtonText}) async {
    if (state.isBusy) return;
    emit(const LibraryState(status: LibraryStatus.picking));

    final String? path;
    try {
      path = await _picker.pick(confirmButtonText: confirmButtonText);
    } catch (error, stackTrace) {
      if (isClosed) return;
      emit(
        LibraryState(
          status: LibraryStatus.failure,
          failure: PlatformFailure(AppFailureReason.folderPickerFailed, cause: error, stackTrace: stackTrace),
        ),
      );
      return;
    }

    if (isClosed) return;
    if (path == null) {
      emit(const LibraryState());
      return;
    }
    await open(path);
  }

  /// Reopens the folder that failed, or starts a new pick when there is none.
  Future<void> retry({String? confirmButtonText}) async {
    if (state.isBusy) return;
    final path = state.pendingPath;
    if (path == null) {
      await pick(confirmButtonText: confirmButtonText);
      return;
    }
    await open(path);
  }

  Future<void> open(String folderPath) async {
    emit(LibraryState(status: LibraryStatus.loading, pendingPath: folderPath));
    final result = await _repository.open(
      folderPath,
      onProgress: (progress) {
        if (isClosed || !state.isLoading) return;
        emit(state.copyWith(openProgress: progress));
      },
    );
    if (isClosed) return;
    result.fold(
      ok: (snapshot) => emit(LibraryState(status: LibraryStatus.ready, snapshot: snapshot)),
      err: (failure) => emit(LibraryState(status: LibraryStatus.failure, failure: failure, pendingPath: folderPath)),
    );
  }

  Future<void> refresh() async {
    final snapshot = state.snapshot;
    if (snapshot == null) return;
    emit(state.copyWith(status: LibraryStatus.loading, clearFailure: true, clearPendingPath: true));
    final result = await _repository.refresh();
    if (isClosed) return;
    result.fold(
      ok: (snapshot) => emit(LibraryState(status: LibraryStatus.ready, snapshot: snapshot)),
      err: (failure) => emit(state.copyWith(status: LibraryStatus.failure, failure: failure)),
    );
  }

  Future<void> closeLibrary() async {
    await _repository.close();
    emit(const LibraryState());
  }

  @override
  Future<void> close() async {
    await _repositorySubscription.cancel();
    return super.close();
  }
}

enum LibraryStatus { initial, picking, loading, ready, failure }

class LibraryState {
  const LibraryState({
    this.status = LibraryStatus.initial,
    this.snapshot,
    this.failure,
    this.pendingPath,
    this.openProgress,
  });

  final LibraryStatus status;
  final LibrarySnapshot? snapshot;
  final AppFailure? failure;

  /// The folder that failed to open, kept so retry does not ask for it again.
  final String? pendingPath;

  /// Progress of the current folder open, when the repository reports it.
  final LibraryOpenProgress? openProgress;

  bool get isOpen => snapshot != null;

  bool get isBusy => status == LibraryStatus.picking || status == LibraryStatus.loading;

  bool get isLoading => status == LibraryStatus.loading;

  bool get isPicking => status == LibraryStatus.picking;

  bool get canRetry => status == LibraryStatus.failure && pendingPath != null;

  LibraryState copyWith({
    LibraryStatus? status,
    LibrarySnapshot? snapshot,
    AppFailure? failure,
    bool clearFailure = false,
    String? pendingPath,
    bool clearPendingPath = false,
    LibraryOpenProgress? openProgress,
    bool clearOpenProgress = false,
  }) {
    return LibraryState(
      status: status ?? this.status,
      snapshot: snapshot ?? this.snapshot,
      failure: clearFailure ? null : (failure ?? this.failure),
      pendingPath: clearPendingPath ? null : (pendingPath ?? this.pendingPath),
      openProgress: clearOpenProgress ? null : (openProgress ?? this.openProgress),
    );
  }
}
