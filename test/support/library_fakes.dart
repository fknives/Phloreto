import 'dart:async';

import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/library/library_cubit.dart';
import 'package:phloreto/platform/folder_picker.dart';

class FakeFolderPicker implements FolderPicker {
  FakeFolderPicker({this.nextPath, this.error, this.onPick});

  String? nextPath;
  Object? error;
  Future<String?> Function()? onPick;
  int calls = 0;

  @override
  Future<String?> pick({String? confirmButtonText}) async {
    calls++;
    if (error != null) throw error!;
    final handler = onPick;
    if (handler != null) return handler();
    return nextPath;
  }
}

/// Configurable [LibraryRepository] double shared by app tests.
class FakeLibraryRepository implements LibraryRepository {
  FakeLibraryRepository({
    LibrarySnapshot? snapshot,
    AppResult<LibrarySnapshot>? openResult,
    this.refreshResult,
    this.openProgress = const [],
    this.onDispose,
  }) : _snapshot = snapshot,
       openResult =
           openResult ??
           (snapshot == null
               ? const Err<LibrarySnapshot, AppFailure>(FolderFailure(AppFailureReason.couldNotReadFolder))
               : Ok<LibrarySnapshot, AppFailure>(snapshot));

  LibrarySnapshot? _snapshot;
  AppResult<LibrarySnapshot> openResult;
  AppResult<LibrarySnapshot>? refreshResult;
  List<LibraryOpenProgress> openProgress;
  AppResult<void> closeResult = const Ok<void, AppFailure>(null);
  final void Function()? onDispose;

  int openCalls = 0;
  int refreshCalls = 0;
  int closeCalls = 0;
  int disposeCalls = 0;
  String? lastOpenPath;

  StreamController<LibrarySnapshot?>? _updates;

  @override
  LibrarySnapshot? get snapshot => _snapshot;

  @override
  Stream<LibrarySnapshot?> get updates => (_updates ??= StreamController<LibrarySnapshot?>.broadcast()).stream;

  @override
  Future<AppResult<LibrarySnapshot>> open(String folderPath, {LibraryOpenProgressCallback? onProgress}) async {
    openCalls++;
    lastOpenPath = folderPath;
    if (onProgress != null) {
      for (final progress in openProgress) {
        onProgress(progress);
      }
    }
    final result = openResult;
    result.fold(
      ok: (snapshot) {
        _snapshot = snapshot;
      },
      err: (_) {
        _snapshot = null;
      },
    );
    return result;
  }

  @override
  Future<AppResult<LibrarySnapshot>> refresh() async {
    refreshCalls++;
    final result = refreshResult ?? openResult;
    result.fold(
      ok: (snapshot) {
        _snapshot = snapshot;
      },
      err: (_) {},
    );
    return result;
  }

  @override
  Future<AppResult<void>> close() async {
    closeCalls++;
    if (closeResult.isErr) return closeResult;
    _snapshot = null;
    _emit(null);
    return closeResult;
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;
    onDispose?.call();
    await _updates?.close();
  }

  void emit(LibrarySnapshot? snapshot) {
    _snapshot = snapshot;
    _emit(snapshot);
  }

  void _emit(LibrarySnapshot? snapshot) {
    (_updates ??= StreamController<LibrarySnapshot?>.broadcast()).add(snapshot);
  }
}

/// Configurable [LibraryCubit] double seeded with a review state.
class FakeLibraryCubit extends LibraryCubit {
  FakeLibraryCubit([LibraryState initial = const LibraryState()]) : super(FakeLibraryRepository(), FakeFolderPicker()) {
    emit(initial);
  }

  int pickCalls = 0;
  int retryCalls = 0;

  @override
  Future<void> pick({String? confirmButtonText}) async {
    pickCalls++;
    emit(const LibraryState(status: LibraryStatus.picking));
  }

  @override
  Future<void> retry({String? confirmButtonText}) async {
    retryCalls++;
  }

  void seed(LibraryState state) => emit(state);
}
