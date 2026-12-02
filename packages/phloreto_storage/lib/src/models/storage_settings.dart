import 'pipeline_identity.dart';
import 'recognition_settings.dart';

/// The single `settings` row of a storage database.
class StorageSettings {
  const StorageSettings({
    required this.pipeline,
    required this.clusterAlgorithm,
    required this.recognition,
    required this.createdAt,
    required this.updatedAt,
  });

  final PipelineIdentity pipeline;
  final String clusterAlgorithm;
  final RecognitionSettings recognition;
  final int createdAt;
  final int updatedAt;

  /// Classifies a proposed settings change without touching the database.
  ///
  /// [SettingsChange.pipelineChanged] means the destructive rebuild flow is required.
  /// [SettingsChange.clusterChanged] only needs a recluster.
  SettingsChange changeFor({PipelineIdentity? pipeline, RecognitionSettings? recognition, String? clusterAlgorithm}) {
    final nextPipeline = pipeline ?? this.pipeline;
    final nextRecognition = recognition ?? this.recognition;
    final nextAlgorithm = clusterAlgorithm ?? this.clusterAlgorithm;

    final pipelineChanged =
        nextPipeline != this.pipeline ||
        nextRecognition.minScore != this.recognition.minScore ||
        nextRecognition.nmsThreshold != this.recognition.nmsThreshold;
    final clusterChanged =
        nextRecognition.maxDistance != this.recognition.maxDistance ||
        nextRecognition.minFaces != this.recognition.minFaces ||
        nextAlgorithm != this.clusterAlgorithm;

    return SettingsChange(pipelineChanged: pipelineChanged, clusterChanged: clusterChanged);
  }

  StorageSettings copyWith({
    PipelineIdentity? pipeline,
    String? clusterAlgorithm,
    RecognitionSettings? recognition,
    int? createdAt,
    int? updatedAt,
  }) {
    return StorageSettings(
      pipeline: pipeline ?? this.pipeline,
      clusterAlgorithm: clusterAlgorithm ?? this.clusterAlgorithm,
      recognition: recognition ?? this.recognition,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() =>
      'StorageSettings(pipeline: $pipeline, '
      'clusterAlgorithm: $clusterAlgorithm, '
      'recognition: $recognition)';
}

/// The result of comparing new settings with the stored ones.
class SettingsChange {
  const SettingsChange({required this.pipelineChanged, required this.clusterChanged});

  /// The detector/recognizer/alignment configuration changed.
  /// The app must warn before discarding face/person data.
  final bool pipelineChanged;

  /// Only grouping settings changed. Recluster from stored embeddings.
  final bool clusterChanged;

  bool get changed => pipelineChanged || clusterChanged;
}
