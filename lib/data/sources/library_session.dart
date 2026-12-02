import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/platform/app_log.dart';
import 'package:phloreto_storage/phloreto_storage.dart';

import '../mappers.dart';
import '../recognition_pipeline.dart';

/// The live storage connection and the folder it belongs to.
typedef OpenedLibrary = ({Storage storage, String folderPath});

/// Opens a [Storage] for a folder. Injected so tests can use a fake.
typedef StorageOpener = Future<Storage> Function({required String folderPath, required RecognitionConfig recognition});

/// Owns the single storage connection for the selected folder.
///
/// Data sources share this session so library and scan operations all see the same open database.
/// It is a connection holder: it exposes no library data of its own.
class LibrarySession {
  LibrarySession({StorageOpener openStorage = _openWithDefaultPipeline, required AppLog log})
    : _openStorage = openStorage,
      _log = log;

  final StorageOpener _openStorage;
  final AppLog _log;
  OpenedLibrary? _open;
  RecognitionConfig _config = RecognitionConfig.defaults;

  bool get isOpen => _open != null;

  /// The recognition settings the open database was opened with.
  RecognitionConfig get recognition => _config;

  void updateRecognition(RecognitionConfig config) => _config = config;

  Future<OpenedLibrary> ensureOpen(String folderPath, {RecognitionConfig? config}) async {
    final existing = _open;
    if (existing != null && existing.folderPath == folderPath) return existing;

    await close();
    _log.bindDirectory('$folderPath/$storageDirectoryName');
    final requested = config ?? _config;
    final storage = await _openStorage(folderPath: folderPath, recognition: requested);
    _config = storage.settings.recognition.toDomain();
    return _open = (storage: storage, folderPath: folderPath);
  }

  /// The open connection for [folderPath], opened or reused as needed.
  Future<Storage> storageFor(String folderPath) async => (await ensureOpen(folderPath)).storage;

  Future<void> close() async {
    final open = _open;
    _open = null;
    try {
      await open?.storage.close();
    } finally {
      _log.unbind();
    }
  }

  static Future<Storage> _openWithDefaultPipeline({
    required String folderPath,
    required RecognitionConfig recognition,
  }) {
    return Storage.open(folderPath: folderPath, pipeline: recognitionPipeline, recognition: recognition.toStorage());
  }
}

/// Runs a storage action against the current session and maps failures.
extension LibrarySessionResult on LibrarySession {
  /// Runs one storage action against the already-open session.
  ///
  /// The caller owns its failure namespace by providing the no-session value and the mapper for storage/action errors.
  Future<Result<T, E>> withStorage<T, E>(
    E noLibraryFailure,
    E Function(Object error, StackTrace stackTrace) mapFailure,
    Future<T> Function(Storage database) action,
  ) async {
    final open = _open;
    if (open == null) return Err<T, E>(noLibraryFailure);

    try {
      return Ok<T, E>(await action(open.storage));
    } catch (error, stackTrace) {
      return Err<T, E>(mapFailure(error, stackTrace));
    }
  }

  /// Streams one storage watch against the already-open session.
  ///
  /// The caller owns its failure namespace by providing the no-session value
  /// and the mapper for storage/watch errors.
  Stream<Result<T, E>> watchWithStorage<T, E>(
    E noLibraryFailure,
    E Function(Object error, StackTrace stackTrace) mapFailure,
    Stream<T> Function(Storage database) watch,
  ) async* {
    final open = _open;
    if (open == null) {
      yield Err<T, E>(noLibraryFailure);
      return;
    }

    try {
      await for (final value in watch(open.storage)) {
        yield Ok<T, E>(value);
      }
    } catch (error, stackTrace) {
      yield Err<T, E>(mapFailure(error, stackTrace));
    }
  }
}
