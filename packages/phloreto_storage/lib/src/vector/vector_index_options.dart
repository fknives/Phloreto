import 'package:dart_hnsw/dart_hnsw.dart';
import 'package:logging/logging.dart';

final Logger _log = Logger('VectorIndexOptions');

/// Immutable HNSW parameters for one index.
///
/// [dimensions] must be positive.
/// The tuning values are clamped to the range hnswlib accepts and a warning is logged,
/// because they are settings that should not make index creation fail.
/// Values restored from a persisted header must already be range-checked by the caller, which rejects rather than clamps.
class VectorIndexOptions {
  VectorIndexOptions({
    required this.identity,
    required this.dimensions,
    int connectivity = 16,
    int efConstruction = 200,
    int efSearch = 64,
  }) : connectivity = _clampOption('connectivity', connectivity, HnswLimits.minM, HnswLimits.maxM),
       efConstruction = _clampOption('efConstruction', efConstruction, 1, HnswLimits.maxEf),
       efSearch = _clampOption('efSearch', efSearch, 1, HnswLimits.maxEf) {
    if (dimensions <= 0) {
      throw ArgumentError.value(dimensions, 'dimensions', 'Must be positive.');
    }
  }

  /// Pipeline identity plus index format version.
  /// A different value makes a persisted index stale, so it must be rebuilt from SQLite.
  final String identity;

  /// Width of every vector in the index.
  final int dimensions;

  /// hnswlib's `M`: neighbours kept per node on each graph layer.
  /// Higher values improve recall at the cost of memory and query work.
  final int connectivity;

  /// Candidate pool size used while inserting.
  /// Higher values build a better graph and only cost build time, not index memory.
  final int efConstruction;

  /// Candidate pool size used while searching.
  /// Higher values improve recall at the cost of query latency.
  final int efSearch;
}

/// Returns [value] clamped to `[minimum]..[maximum]`,
/// logging a warning when it had to change so a bad caller setting is visible instead of silently accepted.
int _clampOption(String name, int value, int minimum, int maximum) {
  if (value >= minimum && value <= maximum) return value;
  final clamped = value < minimum ? minimum : maximum;
  _log.warning('$name $value is outside $minimum..$maximum; using $clamped.');
  return clamped;
}
