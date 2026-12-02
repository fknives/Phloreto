/// User-tunable settings.
///
/// [minScore] and [nmsThreshold] change which faces are detected, so changing them invalidates the detection data.
/// [maxDistance] and [minFaces] only change grouping, so they trigger a recluster without re-running inference.
class RecognitionSettings {
  const RecognitionSettings({
    required this.minScore,
    required this.nmsThreshold,
    required this.maxDistance,
    required this.minFaces,
  });

  final double minScore;
  final double nmsThreshold;
  final double maxDistance;
  final int minFaces;

  RecognitionSettings copyWith({double? minScore, double? nmsThreshold, double? maxDistance, int? minFaces}) {
    return RecognitionSettings(
      minScore: minScore ?? this.minScore,
      nmsThreshold: nmsThreshold ?? this.nmsThreshold,
      maxDistance: maxDistance ?? this.maxDistance,
      minFaces: minFaces ?? this.minFaces,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecognitionSettings &&
          other.minScore == minScore &&
          other.nmsThreshold == nmsThreshold &&
          other.maxDistance == maxDistance &&
          other.minFaces == minFaces;

  @override
  int get hashCode => Object.hash(minScore, nmsThreshold, maxDistance, minFaces);

  @override
  String toString() =>
      'RecognitionSettings(minScore: $minScore, nmsThreshold: $nmsThreshold, '
      'maxDistance: $maxDistance, minFaces: $minFaces)';
}
