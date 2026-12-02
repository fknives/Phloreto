import 'dart:async';
import 'dart:isolate';

import 'package:phloreto_storage/src/constants.dart';
import 'package:phloreto_storage/src/isolate/storage_worker.dart';
import 'package:phloreto_storage/src/isolate/worker_requests.dart';
import 'package:phloreto_storage/src/isolate/worker_responses.dart';
import 'package:phloreto_storage/src/models/models.dart';

/// Starts [StorageWorker.entry] in-process and exposes its command/response ports.
class StorageWorkerHarness {
  StorageWorkerHarness._(this._commands, this._receivePort, this._messages, this._iterator, this._subscription);

  final SendPort _commands;
  final ReceivePort _receivePort;
  final StreamController<Object?> _messages;
  final StreamIterator<Object?> _iterator;
  final StreamSubscription<Object?> _subscription;

  var _closed = false;
  var _stopped = false;

  static Future<StorageWorkerHarness> start({Duration timeout = const Duration(seconds: 2)}) async {
    final receivePort = ReceivePort();
    final commands = Completer<SendPort>();
    final messages = StreamController<Object?>.broadcast();
    final iterator = StreamIterator(messages.stream);

    final subscription = receivePort.listen((message) {
      if (message is SendPort) {
        if (!commands.isCompleted) commands.complete(message);
        return;
      }
      if (!messages.isClosed) messages.add(message);
    });

    StorageWorker.entry(receivePort.sendPort);

    final commandsPort = await commands.future.timeout(timeout);
    return StorageWorkerHarness._(commandsPort, receivePort, messages, iterator, subscription);
  }

  void send(Object? message) => _commands.send(message);

  /// Sends [StorageInitCommand] and returns the worker's first response.
  Future<Object?> initialize({
    required String folderPath,
    required PipelineIdentity pipeline,
    required RecognitionSettings recognition,
    String clusterAlgorithm = defaultClusterAlgorithm,
    Duration timeout = const Duration(seconds: 2),
  }) async {
    send(
      StorageInitCommand(
        folderPath: folderPath,
        pipeline: pipeline,
        recognition: recognition,
        clusterAlgorithm: clusterAlgorithm,
      ),
    );
    final response = await next(timeout: timeout);
    if (response is StorageWorkerStartupError) _stopped = true;
    return response;
  }

  Future<Object?> next({Duration timeout = const Duration(seconds: 2)}) async {
    final hasNext = await _iterator.moveNext().timeout(timeout);
    if (!hasNext) {
      throw StateError('Storage worker stopped without another response.');
    }

    final response = _iterator.current;
    if (response is StorageWorkerFailure || response is StorageStopped) _stopped = true;
    return response;
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;

    if (!_stopped) {
      try {
        send(CloseRequest(0));
        while (!_stopped) {
          final message = await next();
          if (message is StorageStopped) _stopped = true;
        }
      } catch (_) {
        // The worker may already be gone; releasing local resources is enough.
      }
    }

    await _iterator.cancel();
    await _subscription.cancel();
    _receivePort.close();
    await _messages.close();
  }
}
