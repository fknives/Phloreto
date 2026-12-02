import '../models/models.dart';
import '../storage_db.dart';

StorageSettings storageSettingsFromRow(SettingsRow row) {
  return StorageSettings(
    pipeline: PipelineIdentity(
      detectorModel: row.detectorModel,
      detectorVersion: row.detectorVersion,
      recognizerModel: row.recognizerModel,
      recognizerVersion: row.recognizerVersion,
      embeddingDim: row.embeddingDim,
      alignVersion: row.alignVersion,
    ),
    clusterAlgorithm: row.clusterAlgorithm,
    recognition: RecognitionSettings(
      minScore: row.minScore,
      nmsThreshold: row.nmsThreshold,
      maxDistance: row.maxDistance,
      minFaces: row.minFaces,
    ),
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );
}
