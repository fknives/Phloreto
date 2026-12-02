import 'dart:async';

import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_storage/phloreto_storage.dart';
import 'package:stream_transform/stream_transform.dart';

import '../mappers.dart';
import '../sources/sources.dart';

/// [LibraryRepository] backed by the folder manifest and the stored image rows.
///
/// The folder manifest is the authoritative list of files.
/// Everything else comes from the [Storage] connection owned by [LibrarySession].
class LibraryRepositoryImpl implements LibraryRepository {
  LibraryRepositoryImpl(
    this._folders,
    this._session, {
    Duration watchDebounce = const Duration(milliseconds: 200),
    required ImageDimensionsReader dimensions,
  }) : _watchDebounce = watchDebounce,
       _dimensions = CachedImageDimensionsReader(dimensions);

  final ImageFolderSource _folders;
  final LibrarySession _session;
  final Duration _watchDebounce;
  final CachedImageDimensionsReader _dimensions;

  final StreamController<LibrarySnapshot?> _updates = StreamController<LibrarySnapshot?>.broadcast();

  ImageFolder? _manifest;
  int _missingCount = 0;
  LibrarySnapshot? _snapshot;
  StreamSubscription<List<StoredImage>>? _watch;
  Future<AppResult<LibrarySnapshot>>? _inFlight;
  String? _inFlightPath;

  @override
  LibrarySnapshot? get snapshot => _snapshot;

  @override
  Stream<LibrarySnapshot?> get updates => _updates.stream;

  @override
  Future<AppResult<LibrarySnapshot>> open(String folderPath, {LibraryOpenProgressCallback? onProgress}) =>
      _load(folderPath, onProgress: onProgress);

  @override
  Future<AppResult<LibrarySnapshot>> refresh() async {
    final folderPath = _manifest?.rootPath;
    if (folderPath == null) return const Err(FolderFailure(AppFailureReason.noLibraryOpen));
    return _load(folderPath);
  }

  /// Loads [folderPath], sharing an in-flight load for the same folder.
  ///
  /// The cubit's refresh and the scan's pre-refresh can arrive together; they
  /// must not interleave the manifest, stored rows and plan. A load for a
  /// different folder waits for the current one first.
  Future<AppResult<LibrarySnapshot>> _load(String folderPath, {LibraryOpenProgressCallback? onProgress}) async {
    final inFlight = _inFlight;
    if (inFlight != null) {
      if (_inFlightPath == folderPath) return inFlight;
      await inFlight;
    }

    final future = _loadNow(folderPath, onProgress: onProgress);
    _inFlight = future;
    _inFlightPath = folderPath;
    try {
      return await future;
    } finally {
      if (identical(_inFlight, future)) {
        _inFlight = null;
        _inFlightPath = null;
      }
    }
  }

  Future<AppResult<LibrarySnapshot>> _loadNow(String folderPath, {LibraryOpenProgressCallback? onProgress}) async {
    await _stopWatching();
    onProgress?.call(const LibraryOpenProgress(phase: LibraryOpenPhase.scanningFolder));

    final ImageFolder manifest;
    switch (await _folders.read(folderPath)) {
      case Ok<ImageFolder, AppFailure>() && final ok:
        manifest = ok.value;
      case Err<ImageFolder, AppFailure>() && final err:
        return _failedLoad(err.failure);
    }
    onProgress?.call(LibraryOpenProgress(phase: LibraryOpenPhase.openingLibrary, imagesFound: manifest.files.length));
    try {
      final storage = await _session.storageFor(folderPath);
      final plan = await storage.planScan([for (final file in manifest.files) file.toStamp()]);

      _manifest = manifest;
      final imageByPath = {for (final row in plan.images) row.relativePath: row};
      _missingCount = plan.missingImageIds.length;
      final toProbe = [
        for (final file in _imagesToProbe(manifest, plan.pathsToScan, imageByPath))
          if (_dimensions.lookup(file) == null) file,
      ];
      if (toProbe.isNotEmpty) {
        final sizing = LibraryOpenProgress(
          phase: LibraryOpenPhase.readingImageSizes,
          imagesFound: manifest.files.length,
          waitingToScan: plan.pathsToScan.length,
          completed: 0,
          total: toProbe.length,
        );
        final reportProgress = onProgress;
        reportProgress?.call(sizing);
        try {
          await _dimensions.read(
            toProbe,
            onProgress: reportProgress == null
                ? null
                : (completed, total) => reportProgress(sizing.copyWith(completed: completed, total: total)),
          );
        } catch (_) {
          // Best effort
        }
      }

      final snapshot = _setSnapshot(manifest, pendingScanPaths: plan.pathsToScan, imageByPath: imageByPath);
      await _startWatching(manifest);
      return Ok(snapshot);
    } on StorageException catch (error, stackTrace) {
      return _failedLoad(
        StorageFailure(AppFailureReason.couldNotOpenLibraryDatabase, cause: error, stackTrace: stackTrace),
      );
    } catch (error, stackTrace) {
      return _failedLoad(StorageFailure(AppFailureReason.couldNotPrepareLibrary, cause: error, stackTrace: stackTrace));
    }
  }

  Future<AppResult<LibrarySnapshot>> _failedLoad(AppFailure failure) async {
    await _clear();
    _emit(null);
    return Err(failure);
  }

  Future<void> _startWatching(ImageFolder manifest) async {
    try {
      final storage = await _session.storageFor(manifest.rootPath);
      _watch?.cancel();
      _watch = storage
          .watchImages()
          .debounce(_watchDebounce)
          .listen(
            (rows) {
              final current = _snapshot;
              if (current == null) return;
              final imageByPath = {for (final row in rows) row.relativePath: row};
              _setSnapshot(manifest, pendingScanPaths: current.pendingScanPaths, imageByPath: imageByPath);
            },
            onError: (Object _, StackTrace _) {
              // The snapshot keeps its last good value; the next request surfaces the storage failure through its own Result.
            },
            onDone: () => _watch = null,
          );
    } catch (_) {
      // Watching is best effort; requests still surface storage failures.
    }
  }

  Future<void> _stopWatching() async {
    final watch = _watch;
    _watch = null;
    await watch?.cancel();
  }

  static List<ImageFile> _imagesToProbe(
    ImageFolder manifest,
    List<String> pendingScanPaths,
    Map<String, StoredImage> imageById,
  ) {
    final pending = pendingScanPaths.toSet();
    if (pending.isEmpty) return [];

    final toProbe = <ImageFile>[];
    for (final file in manifest.files) {
      if (!pending.contains(file.relativePath)) continue;

      final stored = imageById[file.relativePath];
      final changed = stored == null || stored.sizeBytes != file.sizeBytes || stored.mtimeMs != file.mtimeMs;
      final missingDimensions = stored == null || stored.width <= 0 || stored.height <= 0;
      if (!changed && !missingDimensions) continue;

      toProbe.add(file);
    }

    return toProbe;
  }

  LibrarySnapshot _setSnapshot(
    ImageFolder manifest, {
    required List<String> pendingScanPaths,
    required Map<String, StoredImage> imageByPath,
  }) {
    final snapshot = LibrarySnapshot(
      folderPath: manifest.rootPath,
      images: [
        for (final file in manifest.files)
          file.toDomain(stored: imageByPath[file.relativePath], dimensions: _dimensions.lookup(file)),
      ],
      unreadableDirectories: manifest.unreadableDirectories,
      missingCount: _missingCount,
      pendingScanPaths: pendingScanPaths,
    );
    _snapshot = snapshot;
    _emit(snapshot);
    return snapshot;
  }

  void _emit(LibrarySnapshot? snapshot) {
    if (!_updates.isClosed) _updates.add(snapshot);
  }

  @override
  Future<AppResult<void>> close() async {
    try {
      await _session.close();
    } on StorageException catch (error, stackTrace) {
      return Err(StorageFailure(AppFailureReason.couldNotCloseLibrary, cause: error, stackTrace: stackTrace));
    } catch (error, stackTrace) {
      return Err(StorageFailure(AppFailureReason.couldNotCloseLibrary, cause: error, stackTrace: stackTrace));
    }

    await _clear();
    _emit(null);
    return const Ok<void, AppFailure>(null);
  }

  Future<void> _clear() async {
    await _stopWatching();
    _manifest = null;
    _dimensions.clear();
    _missingCount = 0;
    _snapshot = null;
  }

  @override
  Future<void> dispose() async {
    await _clear();
    await _updates.close();
  }
}
