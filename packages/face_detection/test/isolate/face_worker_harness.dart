import 'dart:async';
import 'dart:isolate';

import 'package:phloreto_face_detection/src/isolate/face_detection_background.dart';
import 'package:phloreto_face_detection/src/isolate/worker_commands.dart';
import 'package:phloreto_face_detection/src/isolate/worker_response.dart';

/// Starts [faceWorkerMain] in-process and exposes its command/response ports.
class FaceWorkerHarness {
  FaceWorkerHarness._(this._commands, this._receivePort, this._responses, this._iterator, this._subscription);

  final SendPort _commands;
  final ReceivePort _receivePort;
  final StreamController<WorkerResponse> _responses;
  final StreamIterator<WorkerResponse> _iterator;
  final StreamSubscription<Object?> _subscription;

  var _closed = false;
  var _stopped = false;

  static Future<FaceWorkerHarness> start({
    required DetectorFactory detectorFactory,
    required RecognizerFactory recognizerFactory,
    Duration timeout = const Duration(seconds: 2),
  }) async {
    final receivePort = ReceivePort();
    final commands = Completer<SendPort>();
    final responses = StreamController<WorkerResponse>.broadcast();
    final iterator = StreamIterator(responses.stream);

    final subscription = receivePort.listen((message) {
      if (message is SendPort) {
        if (!commands.isCompleted) commands.complete(message);
        return;
      }
      if (message is WorkerResponse && !responses.isClosed) {
        responses.add(message);
      }
    });

    faceWorkerMain(receivePort.sendPort, detectorFactory: detectorFactory, recognizerFactory: recognizerFactory);

    final commandsPort = await commands.future.timeout(timeout);
    return FaceWorkerHarness._(commandsPort, receivePort, responses, iterator, subscription);
  }

  void send(WorkerCommand command) => _commands.send(command);

  Future<WorkerResponse> next({Duration timeout = const Duration(seconds: 2)}) async {
    final hasNext = await _iterator.moveNext().timeout(timeout);
    if (!hasNext) {
      throw StateError('faceWorkerMain stopped without another response.');
    }

    final response = _iterator.current;
    if (response is WorkerStopped) _stopped = true;
    return response;
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;

    if (!_stopped) {
      try {
        send(WorkerCommand.shutdown());
        while (!_stopped) {
          await next();
        }
      } catch (_) {
        // The worker may already be gone; releasing local resources is enough.
      }
    }

    await _iterator.cancel();
    await _subscription.cancel();
    _receivePort.close();
    await _responses.close();
  }
}
