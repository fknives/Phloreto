import 'dart:typed_data';

sealed class WorkerCommand {
  factory WorkerCommand.init({
    required Uint8List detectionModel,
    required Uint8List recognitionModel,
    required double minScore,
    required double nmsThreshold,
  }) => WorkerInit._(detectionModel, recognitionModel, minScore, nmsThreshold);

  factory WorkerCommand.shutdown() => WorkerShutdown._();

  factory WorkerCommand.cancel(int requestId) => CancelScan(requestId);

  factory WorkerCommand.scan({required int requestId, required List<String> paths}) => StartScan(requestId, paths);
}

class WorkerInit implements WorkerCommand {
  const WorkerInit._(this.detectionModel, this.recognitionModel, this.minScore, this.nmsThreshold);

  final Uint8List detectionModel;
  final Uint8List recognitionModel;
  final double minScore;
  final double nmsThreshold;
}

class WorkerShutdown implements WorkerCommand {
  const WorkerShutdown._();
}

class StartScan implements WorkerCommand {
  const StartScan(this.requestId, this.paths);

  final int requestId;
  final List<String> paths;
}

class CancelScan implements WorkerCommand {
  const CancelScan(this.requestId);

  final int requestId;
}
