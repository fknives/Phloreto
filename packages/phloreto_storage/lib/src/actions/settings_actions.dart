import 'package:drift/drift.dart';

import '../models/models.dart';
import '../row_to_model/rows.dart';
import '../storage_db.dart';

mixin SettingsActions on StorageDatabaseBase {
  late StorageSettings _current;

  StorageSettings get settings => _current;

  Future<void> initialize({
    required PipelineIdentity pipeline,
    required RecognitionSettings recognition,
    required String clusterAlgorithm,
  }) async {
    final rows = await select(settingsTable).get();
    if (rows.isEmpty) {
      final ts = clock.nowMillis();
      await into(settingsTable).insert(
        SettingsTableCompanion(
          id: const Value(1),
          detectorModel: Value(pipeline.detectorModel),
          detectorVersion: Value(pipeline.detectorVersion),
          recognizerModel: Value(pipeline.recognizerModel),
          recognizerVersion: Value(pipeline.recognizerVersion),
          embeddingDim: Value(pipeline.embeddingDim),
          alignVersion: Value(pipeline.alignVersion),
          clusterAlgorithm: Value(clusterAlgorithm),
          minScore: Value(recognition.minScore),
          nmsThreshold: Value(recognition.nmsThreshold),
          maxDistance: Value(recognition.maxDistance),
          minFaces: Value(recognition.minFaces),
          createdAt: Value(ts),
          updatedAt: Value(ts),
        ),
      );
    }
    _current = storageSettingsFromRow(await select(settingsTable).getSingle());
  }

  Future<SettingsChange> updateSettings({
    PipelineIdentity? pipeline,
    RecognitionSettings? recognition,
    String? clusterAlgorithm,
  }) async {
    final nextPipeline = pipeline ?? _current.pipeline;
    final nextRecognition = recognition ?? _current.recognition;
    final nextAlgorithm = clusterAlgorithm ?? _current.clusterAlgorithm;
    final change = _current.changeFor(
      pipeline: nextPipeline,
      recognition: nextRecognition,
      clusterAlgorithm: nextAlgorithm,
    );
    if (!change.changed) return change;

    final next = StorageSettings(
      pipeline: nextPipeline,
      clusterAlgorithm: nextAlgorithm,
      recognition: nextRecognition,
      createdAt: _current.createdAt,
      updatedAt: clock.nowMillis(),
    );
    await _write(next);
    _current = next;
    return change;
  }

  /// Marks a completed scan. Callers may persist derived state in an override.
  Future<void> markScanComplete() async {}

  Future<void> _write(StorageSettings next) async {
    await (update(settingsTable)..where((t) => t.id.equals(1))).write(
      SettingsTableCompanion(
        detectorModel: Value(next.pipeline.detectorModel),
        detectorVersion: Value(next.pipeline.detectorVersion),
        recognizerModel: Value(next.pipeline.recognizerModel),
        recognizerVersion: Value(next.pipeline.recognizerVersion),
        embeddingDim: Value(next.pipeline.embeddingDim),
        alignVersion: Value(next.pipeline.alignVersion),
        clusterAlgorithm: Value(next.clusterAlgorithm),
        minScore: Value(next.recognition.minScore),
        nmsThreshold: Value(next.recognition.nmsThreshold),
        maxDistance: Value(next.recognition.maxDistance),
        minFaces: Value(next.recognition.minFaces),
        updatedAt: Value(next.updatedAt),
      ),
    );
  }
}
