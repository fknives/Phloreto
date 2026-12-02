import 'dart:async';
import 'dart:isolate';

import '../constants.dart';
import '../models/models.dart';
import '../storage.dart';
import '../storage_exception.dart';
import 'storage_worker.dart';
import 'worker_requests.dart';
import 'worker_responses.dart';

/// The isolate-backed [Storage] implementation.
///
/// The app only sees [Storage]. This class owns the worker lifecycle and the request/response bridge.
class StorageClient implements Storage {
  StorageClient._({
    required Future<void> Function() releaseResources,
    required SendPort commands,
    required StorageSettings settings,
    required String folderPath,
  }) : _releaseResources = releaseResources,
       _commands = commands,
       _settings = settings,
       _folderPath = folderPath;

  static const Duration _sendPortTimeout = Duration(seconds: 10);
  static const Duration _readyTimeout = Duration(seconds: 30);
  static const Duration _shutdownTimeout = Duration(seconds: 5);

  final Future<void> Function() _releaseResources;
  final SendPort _commands;
  final String _folderPath;

  StorageSettings _settings;
  bool _disposed = false;
  bool _closing = false;
  int _nextRequestId = 0;
  int _nextWatchId = 0;
  final Map<int, Completer<StorageResponse>> _pending = {};
  final Map<int, StreamController<List<StoredFace>>> _watches = {};
  final Map<int, StreamController<List<StoredImage>>> _imageWatches = {};
  final Map<int, StreamController<List<Person>>> _personWatches = {};
  final Map<int, StreamController<Person?>> _personDetailWatches = {};
  final Map<int, StreamController<List<StoredImage>>> _personImageWatches = {};
  Completer<void>? _shutdownCompleter;
  Future<void>? _closeFuture;

  /// Opens (and creates if needed) `<folder>/.phloreto/phloreto.db` in a dedicated worker isolate.
  static Future<Storage> open({
    required String folderPath,
    required PipelineIdentity pipeline,
    required RecognitionSettings recognition,
    String clusterAlgorithm = defaultClusterAlgorithm,
  }) async {
    final messages = ReceivePort();
    final exits = ReceivePort();
    final sendPort = Completer<SendPort>();
    final ready = Completer<StorageReady>();
    StorageClient? client;
    RemoteError? failureBeforeClient;
    bool exitedBeforeClient = false;

    final messagesSubscription = messages.listen((message) {
      if (message is SendPort && !sendPort.isCompleted) {
        sendPort.complete(message);
        return;
      }
      if (message is StorageReady && !ready.isCompleted) {
        ready.complete(message);
        return;
      }
      if (message is StorageWorkerStartupError && !ready.isCompleted) {
        ready.completeError(_mapRemote(message.error), StackTrace.current);
        return;
      }
      if (message is StorageWorkerFailure) {
        if (!ready.isCompleted) {
          ready.completeError(_mapRemote(message.error), StackTrace.current);
          return;
        }
        final active = client;
        if (active == null) {
          failureBeforeClient = message.error;
        } else {
          active._handleWorkerFailure(message.error);
        }
        return;
      }
      if (message is StorageStopped) {
        client?._handleStopped();
        return;
      }
      client?._handleMessage(message);
    });

    final exitsSubscription = exits.listen((_) {
      if (!ready.isCompleted) {
        ready.completeError(const StorageException('Storage worker exited during startup.'), StackTrace.current);
        return;
      }
      final active = client;
      if (active == null) {
        exitedBeforeClient = true;
      } else {
        active._handleExit();
      }
    });

    Isolate? isolate;
    Future<void>? releaseFuture;
    Future<void> release() async {
      isolate?.kill(priority: Isolate.immediate);
      await messagesSubscription.cancel();
      await exitsSubscription.cancel();
      messages.close();
      exits.close();
    }

    Future<void> releaseResources() => releaseFuture ??= release();

    try {
      isolate = await Isolate.spawn(
        StorageWorker.entry,
        messages.sendPort,
        debugName: 'phloreto-storage-worker',
        onExit: exits.sendPort,
        errorsAreFatal: true,
      );

      final commands = await sendPort.future.timeout(_sendPortTimeout);
      commands.send(
        StorageInitCommand(
          folderPath: folderPath,
          pipeline: pipeline,
          recognition: recognition,
          clusterAlgorithm: clusterAlgorithm,
        ),
      );

      final started = await ready.future.timeout(_readyTimeout);
      final instance = StorageClient._(
        releaseResources: releaseResources,
        commands: commands,
        settings: started.settings,
        folderPath: folderPath,
      );
      client = instance;

      if (failureBeforeClient != null) {
        Error.throwWithStackTrace(_mapRemote(failureBeforeClient!), StackTrace.current);
      }
      if (exitedBeforeClient) {
        throw const StorageException('Storage worker exited during startup.');
      }
      return instance;
    } catch (error, stackTrace) {
      await releaseResources();
      if (error is StorageException) {
        Error.throwWithStackTrace(error, stackTrace);
      }
      throw StorageException('Could not start the storage worker: $error', cause: error);
    }
  }

  @override
  StorageSettings get settings => _settings;

  @override
  Future<SettingsChange> updateSettings({
    PipelineIdentity? pipeline,
    RecognitionSettings? recognition,
    String? clusterAlgorithm,
  }) async {
    final response = await _send(
      UpdateSettingsRequest(
        _nextRequestId++,
        pipeline: pipeline,
        recognition: recognition,
        clusterAlgorithm: clusterAlgorithm,
      ),
    );
    return switch (response) {
      UpdateSettingsResponse() => response.change,
      _ => throw _unexpectedResponse(response),
    };
  }

  @override
  Future<void> markScanComplete() => _sendVoid(MarkScanCompleteRequest(_nextRequestId++));

  @override
  Future<void> recluster() => _sendVoid(ReclusterRequest(_nextRequestId++));

  @override
  Future<void> resetFaceData() => _sendVoid(ResetFaceDataRequest(_nextRequestId++));

  @override
  Future<StorageStats> stats() async {
    final response = await _send(StorageStatsRequest(_nextRequestId++));
    return switch (response) {
      StorageStatsResponse() => response.stats,
      _ => throw _unexpectedResponse(response),
    };
  }

  @override
  Future<void> invalidateVectorIndex() => _sendVoid(InvalidateVectorIndexRequest(_nextRequestId++));

  @override
  Future<void> deleteDatabase() => _sendVoid(DeleteDatabaseRequest(_nextRequestId++, _folderPath));

  @override
  Future<StoredImage?> imageByRelativePath(String relativePath) async {
    final response = await _send(ImageByRelativePathRequest(_nextRequestId++, relativePath));
    return switch (response) {
      ImageByRelativePathResponse() => response.image,
      _ => throw _unexpectedResponse(response),
    };
  }

  @override
  Stream<List<StoredImage>> watchImages() {
    if (_disposed || _closing) {
      return Stream<List<StoredImage>>.error(const StorageException('Storage is closed.'));
    }

    final watchId = _nextWatchId++;
    final controller = StreamController<List<StoredImage>>();
    _imageWatches[watchId] = controller;

    controller.onListen = () {
      if (_disposed || _closing) {
        controller.addError(const StorageException('Storage is closed.'));
        unawaited(controller.close());
        return;
      }
      try {
        _commands.send(WatchImagesStartRequest(watchId));
      } catch (error) {
        _imageWatches.remove(watchId);
        controller.addError(StorageException('Could not start watching the library: $error', cause: error));
        unawaited(controller.close());
      }
    };

    controller.onCancel = () {
      _imageWatches.remove(watchId);
      if (_disposed || _closing) return;
      try {
        _commands.send(WatchCancelRequest(watchId));
      } catch (_) {
        // The worker is already gone; there is nothing left to cancel.
      }
    };

    return controller.stream;
  }

  @override
  Stream<List<Person>> watchPersons() {
    if (_disposed || _closing) {
      return Stream<List<Person>>.error(const StorageException('Storage is closed.'));
    }

    final watchId = _nextWatchId++;
    final controller = StreamController<List<Person>>();
    _personWatches[watchId] = controller;

    controller.onListen = () {
      if (_disposed || _closing) {
        controller.addError(const StorageException('Storage is closed.'));
        unawaited(controller.close());
        return;
      }
      try {
        _commands.send(WatchPersonsStartRequest(watchId));
      } catch (error) {
        _personWatches.remove(watchId);
        controller.addError(StorageException('Could not start watching people: $error', cause: error));
        unawaited(controller.close());
      }
    };

    controller.onCancel = () {
      _personWatches.remove(watchId);
      if (_disposed || _closing) return;
      try {
        _commands.send(WatchCancelRequest(watchId));
      } catch (_) {
        // The worker is already gone; there is nothing left to cancel.
      }
    };

    return controller.stream;
  }

  @override
  Stream<Person?> watchPerson(int personId) {
    if (_disposed || _closing) {
      return Stream<Person?>.error(const StorageException('Storage is closed.'));
    }

    final watchId = _nextWatchId++;
    final controller = StreamController<Person?>();
    _personDetailWatches[watchId] = controller;

    controller.onListen = () {
      if (_disposed || _closing) {
        controller.addError(const StorageException('Storage is closed.'));
        unawaited(controller.close());
        return;
      }
      try {
        _commands.send(WatchPersonStartRequest(watchId, personId));
      } catch (error) {
        _personDetailWatches.remove(watchId);
        controller.addError(StorageException('Could not start watching this person: $error', cause: error));
        unawaited(controller.close());
      }
    };

    controller.onCancel = () {
      _personDetailWatches.remove(watchId);
      if (_disposed || _closing) return;
      try {
        _commands.send(WatchCancelRequest(watchId));
      } catch (_) {
        // The worker is already gone; there is nothing left to cancel.
      }
    };

    return controller.stream;
  }

  @override
  Stream<List<StoredImage>> watchImagesForPerson(int personId, {ImageSortOrder order = ImageSortOrder.name}) {
    if (_disposed || _closing) {
      return Stream<List<StoredImage>>.error(const StorageException('Storage is closed.'));
    }

    final watchId = _nextWatchId++;
    final controller = StreamController<List<StoredImage>>();
    _personImageWatches[watchId] = controller;

    controller.onListen = () {
      if (_disposed || _closing) {
        controller.addError(const StorageException('Storage is closed.'));
        unawaited(controller.close());
        return;
      }
      try {
        _commands.send(WatchPersonImagesStartRequest(watchId, personId, order));
      } catch (error) {
        _personImageWatches.remove(watchId);
        controller.addError(StorageException("Could not start watching this person's images: $error", cause: error));
        unawaited(controller.close());
      }
    };

    controller.onCancel = () {
      _personImageWatches.remove(watchId);
      if (_disposed || _closing) return;
      try {
        _commands.send(WatchCancelRequest(watchId));
      } catch (_) {
        // The worker is already gone; there is nothing left to cancel.
      }
    };

    return controller.stream;
  }

  @override
  Future<ScanPlan> planScan(Iterable<ImageStamp> files) async {
    final response = await _send(PlanScanRequest(_nextRequestId++, files.toList()));
    return switch (response) {
      PlanScanResponse() => response.plan,
      _ => throw _unexpectedResponse(response),
    };
  }

  @override
  Future<StoredImage> saveImageResult({
    required String relativePath,
    required int width,
    required int height,
    required int sizeBytes,
    required int mtimeMs,
    required List<NewFace> detectedFaces,
    String? error,
  }) async {
    final response = await _send(
      SaveImageResultRequest(
        _nextRequestId++,
        relativePath: relativePath,
        width: width,
        height: height,
        sizeBytes: sizeBytes,
        mtimeMs: mtimeMs,
        detectedFaces: detectedFaces,
        error: error,
      ),
    );
    return switch (response) {
      SaveImageResultResponse() => response.image,
      _ => throw _unexpectedResponse(response),
    };
  }

  @override
  Stream<List<StoredFace>> watchFacesForImage(String relativePath) {
    if (_disposed || _closing) {
      return Stream<List<StoredFace>>.error(const StorageException('Storage is closed.'));
    }

    final watchId = _nextWatchId++;
    final controller = StreamController<List<StoredFace>>();
    _watches[watchId] = controller;

    controller.onListen = () {
      if (_disposed || _closing) {
        controller.addError(const StorageException('Storage is closed.'));
        unawaited(controller.close());
        return;
      }
      try {
        _commands.send(WatchStartRequest(watchId, relativePath));
      } catch (error) {
        _watches.remove(watchId);
        controller.addError(StorageException('Could not start watching the image: $error', cause: error));
        unawaited(controller.close());
      }
    };

    controller.onCancel = () {
      _watches.remove(watchId);
      if (_disposed || _closing) return;
      try {
        _commands.send(WatchCancelRequest(watchId));
      } catch (_) {
        // The worker is already gone; there is nothing left to cancel.
      }
    };

    return controller.stream;
  }

  @override
  Future<Person?> personById(int personId) async {
    final response = await _send(PersonByIdRequest(_nextRequestId++, personId));
    return switch (response) {
      PersonResponse() => response.person,
      _ => throw _unexpectedResponse(response),
    };
  }

  @override
  Future<List<StoredImage>> imageNeighboursForPerson(
    int personId,
    String relativePath, {
    ImageSortOrder order = ImageSortOrder.name,
  }) async {
    final response = await _send(ImageNeighboursForPersonRequest(_nextRequestId++, personId, relativePath, order));
    return switch (response) {
      ImageNeighboursForPersonResponse() => response.images,
      _ => throw _unexpectedResponse(response),
    };
  }

  @override
  Future<void> renamePerson(int personId, String? name) {
    return _sendVoid(RenamePersonRequest(_nextRequestId++, personId, name));
  }

  @override
  Future<void> setPersonPinned(int personId, bool pinned) {
    return _sendVoid(SetPersonPinnedRequest(_nextRequestId++, personId, pinned));
  }

  @override
  Future<void> setPersonAvatar(int personId, int? faceId) {
    return _sendVoid(SetPersonAvatarRequest(_nextRequestId++, personId, faceId));
  }

  @override
  Future<void> mergePersons({required Iterable<int> sourcePersonIds, required int targetPersonId}) {
    return _sendVoid(MergePersonsRequest(_nextRequestId++, sourcePersonIds.toList(growable: false), targetPersonId));
  }

  @override
  Future<void> assignFaceToPerson(int faceId, int personId) {
    return _sendVoid(AssignFaceToPersonRequest(_nextRequestId++, faceId, personId));
  }

  @override
  Future<Person> createPersonForFace(int faceId, {required String name}) async {
    final response = await _send(CreatePersonForFaceRequest(_nextRequestId++, faceId, name));
    return switch (response) {
      PersonResponse() when response.person != null => response.person!,
      _ => throw _unexpectedResponse(response),
    };
  }

  @override
  Future<void> close() => _closeFuture ??= _close();

  Future<void> _close() async {
    if (!_disposed) {
      _closing = true;
      final stopped = Completer<void>();
      _shutdownCompleter = stopped;
      try {
        _commands.send(CloseRequest(_nextRequestId++));
      } catch (_) {
        // The worker is already gone.
      }

      try {
        await stopped.future.timeout(_shutdownTimeout);
      } on TimeoutException {
        // Fall through and kill the isolate.
      } finally {
        _disposed = true;
        _closing = false;
      }

      for (final completer in _pending.values) {
        if (!completer.isCompleted) completer.completeError(const StorageException('Storage is closed.'));
      }
      _pending.clear();

      for (final controller in _watches.values) {
        if (!controller.isClosed) unawaited(controller.close());
      }
      _watches.clear();
      for (final controller in _imageWatches.values) {
        if (!controller.isClosed) unawaited(controller.close());
      }
      _imageWatches.clear();
      for (final controller in _personWatches.values) {
        if (!controller.isClosed) unawaited(controller.close());
      }
      _personWatches.clear();
      for (final controller in _personDetailWatches.values) {
        if (!controller.isClosed) unawaited(controller.close());
      }
      _personDetailWatches.clear();
      for (final controller in _personImageWatches.values) {
        if (!controller.isClosed) unawaited(controller.close());
      }
      _personImageWatches.clear();
    }

    await _releaseResources();
  }

  Future<StorageResponse> _send(StorageRequest request) async {
    final response = await _request(request);
    if (response is StorageFailure) _throwRemote(response.error);

    final settings = switch (response) {
      UpdateSettingsResponse() => response.settings,
      StorageVoidResponse() => response.settings,
      _ => null,
    };
    if (settings != null) _settings = settings;
    return response;
  }

  Future<void> _sendVoid(StorageRequest request) async {
    final response = await _send(request);
    if (response is! StorageVoidResponse) throw _unexpectedResponse(response);
  }

  StorageException _unexpectedResponse(StorageResponse response) {
    return StorageException('Unexpected storage response: ${response.runtimeType}');
  }

  Future<StorageResponse> _request(StorageRequest request) {
    if (_disposed || _closing) {
      return Future<StorageResponse>.error(const StorageException('Storage is closed.'));
    }

    final completer = Completer<StorageResponse>();
    _pending[request.id] = completer;
    try {
      _commands.send(request);
    } catch (error, stackTrace) {
      _pending.remove(request.id);
      Error.throwWithStackTrace(StorageException('Could not send a storage request: $error', cause: error), stackTrace);
    }
    return completer.future;
  }

  void _handleMessage(Object? message) {
    if (message is StorageResponse) {
      final completer = _pending.remove(message.id);
      if (completer != null && !completer.isCompleted) {
        completer.complete(message);
      }
      return;
    }

    if (message is StorageWatchEvent) {
      _watches[message.watchId]?.add(message.faces);
      return;
    }

    if (message is StorageImagesWatchEvent) {
      _imageWatches[message.watchId]?.add(message.images);
      return;
    }

    if (message is StoragePersonsWatchEvent) {
      _personWatches[message.watchId]?.add(message.people);
      return;
    }

    if (message is StoragePersonWatchEvent) {
      _personDetailWatches[message.watchId]?.add(message.person);
      return;
    }

    if (message is StoragePersonImagesWatchEvent) {
      _personImageWatches[message.watchId]?.add(message.images);
      return;
    }

    if (message is StorageWatchError) {
      final faceController = _watches.remove(message.watchId);
      if (faceController != null && !faceController.isClosed) {
        faceController.addError(_mapRemote(message.error));
        unawaited(faceController.close());
      }
      final imageController = _imageWatches.remove(message.watchId);
      if (imageController != null && !imageController.isClosed) {
        imageController.addError(_mapRemote(message.error));
        unawaited(imageController.close());
      }
      final personController = _personWatches.remove(message.watchId);
      if (personController != null && !personController.isClosed) {
        personController.addError(_mapRemote(message.error));
        unawaited(personController.close());
      }
      final personDetailController = _personDetailWatches.remove(message.watchId);
      if (personDetailController != null && !personDetailController.isClosed) {
        personDetailController.addError(_mapRemote(message.error));
        unawaited(personDetailController.close());
      }
      final personImageController = _personImageWatches.remove(message.watchId);
      if (personImageController != null && !personImageController.isClosed) {
        personImageController.addError(_mapRemote(message.error));
        unawaited(personImageController.close());
      }
      return;
    }

    if (message is StorageWatchDone) {
      final faceController = _watches.remove(message.watchId);
      if (faceController != null && !faceController.isClosed) unawaited(faceController.close());
      final imageController = _imageWatches.remove(message.watchId);
      if (imageController != null && !imageController.isClosed) unawaited(imageController.close());
      final personController = _personWatches.remove(message.watchId);
      if (personController != null && !personController.isClosed) unawaited(personController.close());
      final personDetailController = _personDetailWatches.remove(message.watchId);
      if (personDetailController != null && !personDetailController.isClosed) unawaited(personDetailController.close());
      final personImageController = _personImageWatches.remove(message.watchId);
      if (personImageController != null && !personImageController.isClosed) unawaited(personImageController.close());
      return;
    }

    if (message is StorageWorkerFailure) {
      _handleWorkerFailure(message.error);
    }
  }

  void _handleStopped() {
    final shutdown = _shutdownCompleter;
    if (shutdown != null && !shutdown.isCompleted) shutdown.complete();
  }

  void _handleWorkerFailure(RemoteError error) {
    _fail(_mapRemote(error));
  }

  void _handleExit() {
    final shutdown = _shutdownCompleter;
    if (shutdown != null && !shutdown.isCompleted) shutdown.complete();
    if (_disposed || _closing) return;
    _fail(const StorageException('Storage worker exited unexpectedly.'));
  }

  void _fail(StorageException error) {
    if (_disposed) return;
    _disposed = true;

    for (final completer in _pending.values) {
      if (!completer.isCompleted) completer.completeError(error);
    }
    _pending.clear();

    for (final controller in _watches.values) {
      if (!controller.isClosed) {
        controller.addError(error);
        unawaited(controller.close());
      }
    }
    _watches.clear();

    for (final controller in _imageWatches.values) {
      if (!controller.isClosed) {
        controller.addError(error);
        unawaited(controller.close());
      }
    }
    _imageWatches.clear();

    for (final controller in _personWatches.values) {
      if (!controller.isClosed) {
        controller.addError(error);
        unawaited(controller.close());
      }
    }
    _personWatches.clear();

    for (final controller in _personDetailWatches.values) {
      if (!controller.isClosed) {
        controller.addError(error);
        unawaited(controller.close());
      }
    }
    _personDetailWatches.clear();

    for (final controller in _personImageWatches.values) {
      if (!controller.isClosed) {
        controller.addError(error);
        unawaited(controller.close());
      }
    }
    _personImageWatches.clear();

    final shutdown = _shutdownCompleter;
    if (shutdown != null && !shutdown.isCompleted) shutdown.complete();
    unawaited(_releaseResources());
  }
}

Never _throwRemote(RemoteError error) {
  final exception = _mapRemote(error);
  final trace = error.stackTrace == null ? StackTrace.current : StackTrace.fromString(error.stackTrace!);
  Error.throwWithStackTrace(exception, trace);
}

StorageException _mapRemote(RemoteError error) {
  return switch (error.kind) {
    RemoteErrorKind.storage => StorageException(error.message),
    RemoteErrorKind.schemaTooNew => StorageSchemaTooNewException(error.message),
    RemoteErrorKind.notPhloreto => NotAPhloretoStorageException(error.message),
    RemoteErrorKind.unexpected => StorageException(error.message, cause: error.type),
  };
}
