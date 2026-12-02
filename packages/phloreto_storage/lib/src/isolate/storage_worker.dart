import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;

import '../constants.dart';
import '../logging.dart';
import '../models/models.dart';
import '../storage_database.dart';
import '../storage_exception.dart';
import 'worker_requests.dart';
import 'worker_responses.dart';

/// The storage worker isolate.
///
/// The isolate entry point creates one [StorageWorker],
/// and every subsequent message is handled by an instance method on this class.
class StorageWorker {
  StorageWorker._(this._client);

  /// Isolate entry point.
  static void entry(SendPort clientPort) {
    configureStorageLogging();
    final commands = ReceivePort();
    clientPort.send(commands.sendPort);
    unawaited(StorageWorker._(clientPort)._run(commands));
  }

  final SendPort _client;
  final Map<int, StreamSubscription<List<StoredFace>>> _watches = {};
  final Map<int, StreamSubscription<List<StoredImage>>> _imageWatches = {};
  final Map<int, StreamSubscription<List<Person>>> _personWatches = {};
  final Map<int, StreamSubscription<Person?>> _personDetailWatches = {};
  final Map<int, StreamSubscription<List<StoredImage>>> _personImageWatches = {};
  final Map<int, String> _faceWatchPaths = {};
  final Set<int> _imageWatchIds = {};
  final Set<int> _personWatchIds = {};
  final Map<int, int> _personDetailWatchIds = {};
  final Map<int, ({int personId, ImageSortOrder order})> _personImageWatchIds = {};
  StorageDatabase? _storage;

  Future<void> _run(ReceivePort commands) async {
    try {
      await for (final message in commands) {
        if (await _handleMessage(message)) return;
      }
    } catch (error, stackTrace) {
      _client.send(StorageWorkerFailure(_remoteError(error, stackTrace)));
    } finally {
      await _dispose();
      commands.close();
    }
  }

  /// Handles one message. Returns true when the worker should stop.
  Future<bool> _handleMessage(Object? message) async {
    switch (message) {
      case StorageInitCommand():
        return !await _initialize(message);
      case CloseRequest():
        await _shutdown();
        return true;
      case WatchStartRequest():
        await _startWatch(message);
        return false;
      case WatchImagesStartRequest():
        await _startImageWatch(message);
        return false;
      case WatchPersonsStartRequest():
        await _startPersonWatch(message);
        return false;
      case WatchPersonStartRequest():
        await _startPersonDetailWatch(message);
        return false;
      case WatchPersonImagesStartRequest():
        await _startPersonImageWatch(message);
        return false;
      case WatchCancelRequest():
        await _cancelWatch(message);
        return false;
      case StorageRequest():
        await _handleRequest(message);
        return false;
      default:
        _client.send(
          StorageWorkerFailure(
            RemoteError(
              kind: RemoteErrorKind.unexpected,
              message: 'Unrecognized storage worker message: ${message.runtimeType}',
            ),
          ),
        );
        return true;
    }
  }

  Future<bool> _initialize(StorageInitCommand command) async {
    if (_storage != null) {
      _client.send(
        const StorageWorkerStartupError(
          RemoteError(kind: RemoteErrorKind.unexpected, message: 'Storage worker is already initialized.'),
        ),
      );
      return false;
    }

    try {
      final storage = StorageDatabase.open(folderPath: command.folderPath);
      _storage = storage;
      await storage.initialize(
        pipeline: command.pipeline,
        recognition: command.recognition,
        clusterAlgorithm: command.clusterAlgorithm,
      );
      _client.send(StorageReady(settings: storage.settings));
      return true;
    } catch (error, stackTrace) {
      _client.send(StorageWorkerStartupError(_remoteError(error, stackTrace)));
      await _closeQuietly(_storage);
      _storage = null;
      return false;
    }
  }

  Future<void> _shutdown() async {
    await _dispose();
    _client.send(const StorageStopped());
  }

  Future<void> _startWatch(WatchStartRequest request) async {
    _faceWatchPaths[request.id] = request.relativePath;
    await _subscribeFaceWatch(request.id, request.relativePath);
  }

  Future<void> _subscribeFaceWatch(int id, String relativePath) async {
    final storage = _storage;
    if (storage == null) {
      return _client.send(_createNotInitializedError());
    }

    await _watches.remove(id)?.cancel();
    try {
      final subscription = storage
          .watchFacesForImage(relativePath)
          .listen(
            (faces) => _client.send(StorageWatchEvent(id, faces)),
            onError: (Object error, StackTrace stackTrace) {
              _client.send(StorageWatchError(id, _remoteError(error, stackTrace)));
            },
            onDone: () => _client.send(StorageWatchDone(id)),
          );
      _watches[id] = subscription;
    } catch (error, stackTrace) {
      _faceWatchPaths.remove(id);
      _client.send(StorageWatchError(id, _remoteError(error, stackTrace)));
    }
  }

  Future<void> _cancelWatch(WatchCancelRequest request) async {
    _faceWatchPaths.remove(request.id);
    _imageWatchIds.remove(request.id);
    _personWatchIds.remove(request.id);
    _personDetailWatchIds.remove(request.id);
    _personImageWatchIds.remove(request.id);
    await _watches.remove(request.id)?.cancel();
    await _imageWatches.remove(request.id)?.cancel();
    await _personWatches.remove(request.id)?.cancel();
    await _personDetailWatches.remove(request.id)?.cancel();
    await _personImageWatches.remove(request.id)?.cancel();
  }

  Future<void> _startImageWatch(WatchImagesStartRequest request) async {
    _imageWatchIds.add(request.id);
    await _subscribeImageWatch(request.id);
  }

  Future<void> _subscribeImageWatch(int id) async {
    final storage = _storage;
    if (storage == null) {
      return _client.send(_createNotInitializedError());
    }

    await _imageWatches.remove(id)?.cancel();
    try {
      final subscription = storage.watchImages().listen(
        (images) => _client.send(StorageImagesWatchEvent(id, images)),
        onError: (Object error, StackTrace stackTrace) {
          _client.send(StorageWatchError(id, _remoteError(error, stackTrace)));
        },
        onDone: () => _client.send(StorageWatchDone(id)),
      );
      _imageWatches[id] = subscription;
    } catch (error, stackTrace) {
      _imageWatchIds.remove(id);
      _client.send(StorageWatchError(id, _remoteError(error, stackTrace)));
    }
  }

  Future<void> _startPersonWatch(WatchPersonsStartRequest request) async {
    _personWatchIds.add(request.id);
    await _subscribePersonWatch(request.id);
  }

  Future<void> _subscribePersonWatch(int id) async {
    final storage = _storage;
    if (storage == null) {
      return _client.send(_createNotInitializedError());
    }

    await _personWatches.remove(id)?.cancel();
    try {
      final subscription = storage.watchPersons().listen(
        (people) => _client.send(StoragePersonsWatchEvent(id, people)),
        onError: (Object error, StackTrace stackTrace) {
          _client.send(StorageWatchError(id, _remoteError(error, stackTrace)));
        },
        onDone: () => _client.send(StorageWatchDone(id)),
      );
      _personWatches[id] = subscription;
    } catch (error, stackTrace) {
      _personWatchIds.remove(id);
      _client.send(StorageWatchError(id, _remoteError(error, stackTrace)));
    }
  }

  Future<void> _startPersonDetailWatch(WatchPersonStartRequest request) async {
    _personDetailWatchIds[request.id] = request.personId;
    await _subscribePersonDetailWatch(request.id, request.personId);
  }

  Future<void> _subscribePersonDetailWatch(int id, int personId) async {
    final storage = _storage;
    if (storage == null) {
      return _client.send(_createNotInitializedError());
    }

    await _personDetailWatches.remove(id)?.cancel();
    try {
      final subscription = storage
          .watchPerson(personId)
          .listen(
            (person) => _client.send(StoragePersonWatchEvent(id, person)),
            onError: (Object error, StackTrace stackTrace) {
              _client.send(StorageWatchError(id, _remoteError(error, stackTrace)));
            },
            onDone: () => _client.send(StorageWatchDone(id)),
          );
      _personDetailWatches[id] = subscription;
    } catch (error, stackTrace) {
      _personDetailWatchIds.remove(id);
      _client.send(StorageWatchError(id, _remoteError(error, stackTrace)));
    }
  }

  Future<void> _startPersonImageWatch(WatchPersonImagesStartRequest request) async {
    _personImageWatchIds[request.id] = (personId: request.personId, order: request.order);
    await _subscribePersonImageWatch(request.id, request.personId, request.order);
  }

  Future<void> _subscribePersonImageWatch(int id, int personId, ImageSortOrder order) async {
    final storage = _storage;
    if (storage == null) {
      return _client.send(_createNotInitializedError());
    }

    await _personImageWatches.remove(id)?.cancel();
    try {
      final subscription = storage
          .watchImagesForPerson(personId, order: order)
          .listen(
            (images) => _client.send(StoragePersonImagesWatchEvent(id, images)),
            onError: (Object error, StackTrace stackTrace) {
              _client.send(StorageWatchError(id, _remoteError(error, stackTrace)));
            },
            onDone: () => _client.send(StorageWatchDone(id)),
          );
      _personImageWatches[id] = subscription;
    } catch (error, stackTrace) {
      _personImageWatchIds.remove(id);
      _client.send(StorageWatchError(id, _remoteError(error, stackTrace)));
    }
  }

  Future<void> _handleRequest(StorageRequest request) async {
    final storage = _storage;
    if (storage == null) {
      return _client.send(_createNotInitializedError());
    }

    try {
      _client.send(await _dispatch(storage, request));
    } catch (error, stackTrace) {
      _client.send(StorageFailure(request.id, _remoteError(error, stackTrace)));
    }
  }

  StorageWorkerStartupError _createNotInitializedError() => const StorageWorkerStartupError(
    RemoteError(kind: RemoteErrorKind.unexpected, message: 'Storage worker received a command before initialization.'),
  );

  Future<void> _dispose() async {
    await _stopWatches(notifyClient: true, keepRegistrations: false);
    await _closeQuietly(_storage);
    _storage = null;
  }

  /// Cancels the live subscriptions.
  ///
  /// [notifyClient] sends [StorageWatchDone] so the client closes its streams.
  /// [keepRegistrations] keeps the watch ids/paths
  /// so a database reopen can restart the same watches instead of terminating them.
  Future<void> _stopWatches({required bool notifyClient, required bool keepRegistrations}) async {
    if (notifyClient) {
      for (final id in _watches.keys) {
        _client.send(StorageWatchDone(id));
      }
      for (final id in _imageWatches.keys) {
        _client.send(StorageWatchDone(id));
      }
      for (final id in _personWatches.keys) {
        _client.send(StorageWatchDone(id));
      }
      for (final id in _personDetailWatches.keys) {
        _client.send(StorageWatchDone(id));
      }
      for (final id in _personImageWatches.keys) {
        _client.send(StorageWatchDone(id));
      }
    }

    for (final subscription in _watches.values) {
      await subscription.cancel();
    }
    _watches.clear();
    for (final subscription in _imageWatches.values) {
      await subscription.cancel();
    }
    _imageWatches.clear();
    for (final subscription in _personWatches.values) {
      await subscription.cancel();
    }
    _personWatches.clear();
    for (final subscription in _personDetailWatches.values) {
      await subscription.cancel();
    }
    _personDetailWatches.clear();
    for (final subscription in _personImageWatches.values) {
      await subscription.cancel();
    }
    _personImageWatches.clear();

    if (!keepRegistrations) {
      _faceWatchPaths.clear();
      _imageWatchIds.clear();
      _personWatchIds.clear();
      _personDetailWatchIds.clear();
      _personImageWatchIds.clear();
    }
  }

  Future<void> _restartWatches() async {
    for (final entry in _faceWatchPaths.entries.toList(growable: false)) {
      await _subscribeFaceWatch(entry.key, entry.value);
    }
    for (final id in _imageWatchIds.toList(growable: false)) {
      await _subscribeImageWatch(id);
    }
    for (final id in _personWatchIds.toList(growable: false)) {
      await _subscribePersonWatch(id);
    }
    for (final entry in _personDetailWatchIds.entries.toList(growable: false)) {
      await _subscribePersonDetailWatch(entry.key, entry.value);
    }
    for (final entry in _personImageWatchIds.entries.toList(growable: false)) {
      await _subscribePersonImageWatch(entry.key, entry.value.personId, entry.value.order);
    }
  }

  void _failWatches(Object error, StackTrace stackTrace) {
    final remote = _remoteError(error, stackTrace);
    for (final id in [
      ..._faceWatchPaths.keys,
      ..._imageWatchIds,
      ..._personWatchIds,
      ..._personDetailWatchIds.keys,
      ..._personImageWatchIds.keys,
    ]) {
      _client.send(StorageWatchError(id, remote));
    }
    _faceWatchPaths.clear();
    _imageWatchIds.clear();
    _personWatchIds.clear();
    _personDetailWatchIds.clear();
    _personImageWatchIds.clear();
  }

  Future<StorageResponse> _deleteDatabase(StorageDatabase storage, DeleteDatabaseRequest request) async {
    final settings = storage.settings;
    await _stopWatches(notifyClient: false, keepRegistrations: true);
    await _closeQuietly(_storage);
    _storage = null;

    (Object, StackTrace)? errorWithStackTrace;
    try {
      _deleteDatabaseFiles(request.folderPath);
    } catch (error, stackTrace) {
      errorWithStackTrace = (error, stackTrace);
    }

    try {
      _storage = await _openInitializedStorage(request.folderPath, settings);
    } catch (error, stackTrace) {
      _storage = null;
      _failWatches(error, stackTrace);
      Error.throwWithStackTrace(error, stackTrace);
    }

    await _restartWatches();

    if (errorWithStackTrace != null) {
      final (error, stacktrace) = errorWithStackTrace;
      // The files may be partially gone, but the worker is usable again.
      Error.throwWithStackTrace(error, stacktrace);
    }

    return StorageVoidResponse(request.id, settings: _storage!.settings);
  }

  Future<StorageDatabase> _openInitializedStorage(String folderPath, StorageSettings settings) async {
    final database = StorageDatabase.open(folderPath: folderPath);
    try {
      await database.initialize(
        pipeline: settings.pipeline,
        recognition: settings.recognition,
        clusterAlgorithm: settings.clusterAlgorithm,
      );
      return database;
    } catch (_) {
      await _closeQuietly(database);
      rethrow;
    }
  }

  static void _deleteDatabaseFiles(String folderPath) {
    final directory = p.join(folderPath, storageDirectoryName);
    for (final name in [databaseFileName, '$databaseFileName-wal', '$databaseFileName-shm', vectorIndexFileName]) {
      final file = File(p.join(directory, name));
      try {
        if (file.existsSync()) file.deleteSync();
      } on FileSystemException catch (error) {
        throw StorageException('Could not delete ${file.path}: ${error.message}', cause: error);
      }
    }
  }

  Future<StorageResponse> _dispatch(StorageDatabase storage, StorageRequest request) async {
    switch (request) {
      case UpdateSettingsRequest():
        final change = await storage.updateSettings(
          pipeline: request.pipeline,
          recognition: request.recognition,
          clusterAlgorithm: request.clusterAlgorithm,
        );
        return UpdateSettingsResponse(request.id, change, storage.settings);
      case MarkScanCompleteRequest():
        await storage.markScanComplete();
        return StorageVoidResponse(request.id, settings: storage.settings);
      case ReclusterRequest():
        await storage.recluster();
        return StorageVoidResponse(request.id);
      case ResetFaceDataRequest():
        await storage.resetFaceData();
        return StorageVoidResponse(request.id, settings: storage.settings);
      case StorageStatsRequest():
        return StorageStatsResponse(request.id, await storage.stats());
      case InvalidateVectorIndexRequest():
        await storage.invalidateVectorIndex();
        return StorageVoidResponse(request.id);
      case DeleteDatabaseRequest():
        return _deleteDatabase(storage, request);
      case ImageByRelativePathRequest():
        return ImageByRelativePathResponse(request.id, await storage.imageByRelativePath(request.relativePath));
      case PlanScanRequest():
        return PlanScanResponse(request.id, await storage.planScan(request.files));
      case SaveImageResultRequest():
        return SaveImageResultResponse(
          request.id,
          await storage.saveImageResult(
            relativePath: request.relativePath,
            width: request.width,
            height: request.height,
            sizeBytes: request.sizeBytes,
            mtimeMs: request.mtimeMs,
            detectedFaces: request.detectedFaces,
            error: request.error,
          ),
        );
      case PersonByIdRequest():
        return PersonResponse(request.id, await storage.personById(request.personId));
      case ImageNeighboursForPersonRequest():
        return ImageNeighboursForPersonResponse(
          request.id,
          await storage.imageNeighboursForPerson(request.personId, request.relativePath, order: request.order),
        );
      case RenamePersonRequest():
        await storage.renamePerson(request.personId, request.name);
        return StorageVoidResponse(request.id);
      case SetPersonPinnedRequest():
        await storage.setPersonPinned(request.personId, request.pinned);
        return StorageVoidResponse(request.id);
      case SetPersonAvatarRequest():
        await storage.setPersonAvatar(request.personId, request.faceId);
        return StorageVoidResponse(request.id);
      case MergePersonsRequest():
        await storage.mergePersons(sourcePersonIds: request.sourcePersonIds, targetPersonId: request.targetPersonId);
        return StorageVoidResponse(request.id);
      case AssignFaceToPersonRequest():
        await storage.assignFaceToPerson(request.faceId, request.personId);
        return StorageVoidResponse(request.id);
      case CreatePersonForFaceRequest():
        return PersonResponse(request.id, await storage.createPersonForFace(request.faceId, name: request.name));
      default:
        throw StorageException('Unsupported storage request: $request');
    }
  }

  static RemoteError _remoteError(Object error, StackTrace stackTrace) {
    if (error is StorageSchemaTooNewException) {
      return RemoteError(
        kind: RemoteErrorKind.schemaTooNew,
        message: error.message,
        type: error.runtimeType.toString(),
        stackTrace: stackTrace.toString(),
      );
    }
    if (error is NotAPhloretoStorageException) {
      return RemoteError(
        kind: RemoteErrorKind.notPhloreto,
        message: error.message,
        type: error.runtimeType.toString(),
        stackTrace: stackTrace.toString(),
      );
    }
    if (error is StorageException) {
      return RemoteError(
        kind: RemoteErrorKind.storage,
        message: error.message,
        type: error.runtimeType.toString(),
        stackTrace: stackTrace.toString(),
      );
    }
    return RemoteError(
      kind: RemoteErrorKind.unexpected,
      message: error.toString(),
      type: error.runtimeType.toString(),
      stackTrace: stackTrace.toString(),
    );
  }

  static Future<void> _closeQuietly(StorageDatabase? storage) async {
    try {
      await storage?.close();
    } catch (_) {
      // The worker is shutting down; closing is best effort.
    }
  }
}
