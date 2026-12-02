import 'dart:async';
import 'dart:isolate';

import 'file_helpers.dart';
import 'model.dart';

abstract class IsolateHelper {
  static Future<Map<String, ImageDimensions>> runReadAllWithProgress(
    List<String> paths, {
    required int prefixBytes,
    required int progressStep,
    required DimensionsProgressCallback onProgress,
  }) async {
    final messages = ReceivePort();
    final completed = Completer<Map<String, ImageDimensions>>();
    final subscription = messages.listen((message) {
      switch (message) {
        case _DimensionsProgress():
          onProgress(message.done, message.total);
        case _DimensionsResult():
          if (!completed.isCompleted) completed.complete(message.dimensions);
        case _DimensionsFailure():
          if (!completed.isCompleted) {
            completed.completeError(StateError(message.error), StackTrace.fromString(message.stackTrace));
          }
      }
    });

    Isolate? isolate;
    try {
      isolate = await Isolate.spawn(_readWithProgressEntry, (
        sendPort: messages.sendPort,
        paths: paths,
        prefixBytes: prefixBytes,
        progressStep: progressStep,
      ), debugName: 'phloreto-image-dimensions');
      return await completed.future;
    } finally {
      await subscription.cancel();
      messages.close();
      isolate?.kill(priority: Isolate.immediate);
    }
  }

  static void _readWithProgressEntry(_DimensionsRequest request) {
    void send(_DimensionsResponses response) => request.sendPort.send(response);

    try {
      final result = FileHelpers.readAllWithProgress(
        paths: request.paths,
        prefixBytes: request.prefixBytes,
        progressStep: request.progressStep,
        onProgress: ({required int done, required int total}) {
          send(_DimensionsProgress(done: done, total: total));
        },
      );
      send(_DimensionsResult(result));
    } catch (error, stackTrace) {
      send(_DimensionsFailure('$error', stackTrace.toString()));
    }
  }
}

typedef _DimensionsRequest = ({SendPort sendPort, List<String> paths, int prefixBytes, int progressStep});

sealed class _DimensionsResponses {}

final class _DimensionsProgress implements _DimensionsResponses {
  const _DimensionsProgress({required this.done, required this.total});

  final int done;
  final int total;
}

final class _DimensionsResult implements _DimensionsResponses {
  const _DimensionsResult(this.dimensions);

  final Map<String, ImageDimensions> dimensions;
}

final class _DimensionsFailure implements _DimensionsResponses {
  const _DimensionsFailure(this.error, this.stackTrace);

  final String error;
  final String stackTrace;
}
