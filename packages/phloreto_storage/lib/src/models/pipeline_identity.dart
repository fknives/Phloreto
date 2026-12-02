/// The model/alignment identity that produced a storage generation.
///
/// Bump a version constant whenever the corresponding model assets or preprocessing code change.
class PipelineIdentity {
  const PipelineIdentity({
    required this.detectorModel,
    required this.detectorVersion,
    required this.recognizerModel,
    required this.recognizerVersion,
    required this.embeddingDim,
    required this.alignVersion,
  });

  final String detectorModel;
  final String detectorVersion;
  final String recognizerModel;
  final String recognizerVersion;
  final int embeddingDim;
  final int alignVersion;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PipelineIdentity &&
          other.detectorModel == detectorModel &&
          other.detectorVersion == detectorVersion &&
          other.recognizerModel == recognizerModel &&
          other.recognizerVersion == recognizerVersion &&
          other.embeddingDim == embeddingDim &&
          other.alignVersion == alignVersion;

  @override
  int get hashCode =>
      Object.hash(detectorModel, detectorVersion, recognizerModel, recognizerVersion, embeddingDim, alignVersion);

  @override
  String toString() =>
      'PipelineIdentity($detectorModel/$detectorVersion, '
      '$recognizerModel/$recognizerVersion, dim=$embeddingDim, '
      'align=$alignVersion)';
}
