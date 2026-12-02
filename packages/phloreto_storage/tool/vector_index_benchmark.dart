import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:phloreto_storage/src/constants.dart';
import 'package:phloreto_storage/src/logging.dart';
import 'package:phloreto_storage/src/vector/vector_index.dart';

/// Measures HNSW build/search time and recall against exact cosine search.
///
/// Usage:
///
/// ```bash
/// dart run tool/vector_index_benchmark.dart [count] [dimensions] [queries] [k]
/// ```
///
/// The default is 10k vectors of 512 dimensions, 20 queries and k=10.
Future<void> main(List<String> arguments) async {
  configureStorageLogging();

  final count = arguments.isNotEmpty ? int.parse(arguments[0]) : 10000;
  final dimensions = arguments.length > 1 ? int.parse(arguments[1]) : 512;
  final queryCount = arguments.length > 2 ? int.parse(arguments[2]) : 20;
  final k = arguments.length > 3 ? int.parse(arguments[3]) : 10;

  final random = math.Random(0x50484C52);
  final rssBefore = ProcessInfo.currentRss;

  stdout.writeln('Generating $count vectors ($dimensions dimensions)...');
  final vectors = List<Float32List>.generate(count, (_) => _randomUnitVector(random, dimensions), growable: false);
  final queries = List<Float32List>.generate(queryCount, (_) => _randomUnitVector(random, dimensions), growable: false);

  final index = VectorIndex(
    options: VectorIndexOptions(dimensions: dimensions, identity: 'benchmark'),
    maxElements: math.max(count, vectorIndexSlotHeadroom),
  );
  final build = Stopwatch()..start();
  for (var i = 0; i < count; i++) {
    index.add(i, vectors[i]);
  }
  build.stop();

  final approximateResults = <Set<int>>[];
  final search = Stopwatch()..start();
  for (final query in queries) {
    approximateResults.add(index.search(query, k).map((match) => match.id).toSet());
  }
  search.stop();

  var hits = 0;
  for (var i = 0; i < queries.length; i++) {
    final exact = _exactNeighbours(vectors, queries[i], k).toSet();
    hits += approximateResults[i].intersection(exact).length;
  }

  final rssAfter = ProcessInfo.currentRss;
  final liveCount = index.liveCount;
  index.close();
  final recall = queryCount == 0 ? 0.0 : hits / (queryCount * k);

  stdout
    ..writeln('Vectors:       $count')
    ..writeln('Dimensions:    $dimensions')
    ..writeln('Live index:    $liveCount')
    ..writeln('Build time:    ${build.elapsedMilliseconds} ms')
    ..writeln('Search time:   ${(search.elapsedMicroseconds / queryCount / 1000).toStringAsFixed(3)} ms/query')
    ..writeln('Recall@$k:      ${(recall * 100).toStringAsFixed(1)}%')
    ..writeln('RSS before:    ${_mb(rssBefore)} MB')
    ..writeln('RSS after:     ${_mb(rssAfter)} MB')
    ..writeln('RSS delta:     ${_mb(rssAfter - rssBefore)} MB');
}

Float32List _randomUnitVector(math.Random random, int dimensions) {
  final vector = Float32List(dimensions);
  var norm = 0.0;
  for (var i = 0; i < dimensions; i++) {
    final value = random.nextDouble() * 2 - 1;
    vector[i] = value;
    norm += value * value;
  }
  final inverse = norm == 0 ? 0.0 : 1 / math.sqrt(norm);
  for (var i = 0; i < dimensions; i++) {
    vector[i] *= inverse;
  }
  return vector;
}

List<int> _exactNeighbours(List<Float32List> vectors, Float32List query, int k) {
  final scored = <({int id, double score})>[
    for (var i = 0; i < vectors.length; i++) (id: i, score: _dot(vectors[i], query)),
  ]..sort((a, b) => b.score.compareTo(a.score));

  return [for (final entry in scored.take(k)) entry.id];
}

double _dot(Float32List a, Float32List b) {
  var sum = 0.0;
  for (var i = 0; i < a.length; i++) {
    sum += a[i] * b[i];
  }
  return sum;
}

double _mb(int bytes) => bytes / (1024 * 1024);
