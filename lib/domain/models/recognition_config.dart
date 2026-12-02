/// User-tunable recognition settings.
///
/// `minScore` and `nmsThreshold` are detection settings and invalidate face data.
/// `maxDistance` and `minFaces` are grouping settings and only need a recluster.
class RecognitionConfig {
  const RecognitionConfig({this.minScore = 0.75, this.nmsThreshold = 0.4, this.maxDistance = 0.50, this.minFaces = 3});

  static const defaults = RecognitionConfig();

  final double minScore;
  final double nmsThreshold;
  final double maxDistance;
  final int minFaces;

  RecognitionConfig copyWith({double? minScore, double? nmsThreshold, double? maxDistance, int? minFaces}) {
    return RecognitionConfig(
      minScore: minScore ?? this.minScore,
      nmsThreshold: nmsThreshold ?? this.nmsThreshold,
      maxDistance: maxDistance ?? this.maxDistance,
      minFaces: minFaces ?? this.minFaces,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecognitionConfig &&
          other.minScore == minScore &&
          other.nmsThreshold == nmsThreshold &&
          other.maxDistance == maxDistance &&
          other.minFaces == minFaces;

  @override
  int get hashCode => Object.hash(minScore, nmsThreshold, maxDistance, minFaces);

  @override
  String toString() =>
      'RecognitionConfig(minScore: $minScore, nms: $nmsThreshold, '
      'maxDistance: $maxDistance, minFaces: $minFaces)';
}
