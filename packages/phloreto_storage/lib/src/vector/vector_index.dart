import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dart_hnsw/dart_hnsw.dart';

import '../constants.dart';
import 'vector_index_envelope.dart';
import 'vector_index_options.dart';
import 'vector_match.dart';
import 'vector_slots.dart';

export 'vector_index_options.dart';

/// Native hnswlib index over face embeddings.
///
/// The index is a derived, rebuildable structure.
/// SQLite owns the durable face rows. This class only needs face id and vector.
///
/// The index file is a small Phloreto envelope (identity, dimensions, face ids, ABI tag)
/// followed by hnswlib's native checkpoint bytes.
/// The envelope keeps the storage-level validation and makes a wrong-platform checkpoint rebuild instead of corrupting the index.
class VectorIndex {
  /// Opens a native index.
  ///
  /// [VectorIndexOptions] validates the tuning parameters and clamps them to the range hnswlib accepts.
  /// [maxElements] is the initial slot capacity, clamped to at least 1 and grown as ids are added.
  VectorIndex({required VectorIndexOptions options, int maxElements = vectorIndexSlotHeadroom})
    : this._(options, VectorSlots(capacity: maxElements));

  /// Opens an index whose slot accounting has already been restored.
  VectorIndex._(this._options, this._slots) {
    _index = HnswIndex.open(
      collectionName: _uniqueCollectionName(),
      dimensions: _options.dimensions,
      metric: HnswMetric.cosine,
      maxElements: _slots.capacity,
      m: _options.connectivity,
      efConstruction: _options.efConstruction,
      efSearch: _options.efSearch,
      allowReplaceDeleted: true,
    );
  }

  static const int formatVersion = VectorIndexEnvelope.formatVersion;

  final VectorIndexOptions _options;
  final VectorSlots _slots;
  late final HnswIndex _index;
  bool _closed = false;

  /// Pipeline identity plus index format version.
  /// A different value makes a persisted index stale, so it must be rebuilt from SQLite.
  String get identity => _options.identity;

  /// Width of every vector in the index.
  int get dimensions => _options.dimensions;

  /// hnswlib's `M`: neighbours kept per node on each graph layer.
  int get connectivity => _options.connectivity;

  /// Candidate pool size used while inserting.
  int get efConstruction => _options.efConstruction;

  /// Candidate pool size used while searching.
  int get efSearch => _options.efSearch;

  /// Number of live (non-deleted) vectors in the index.
  int get liveCount => _slots.liveCount;

  /// Native slot capacity. Grows as ids are added.
  int get capacity => _slots.capacity;

  bool contains(int id) => _slots.contains(id);

  /// Adds or replaces one face vector.
  void add(int id, Float32List vector) {
    _ensureOpen();
    if (vector.length != dimensions) {
      throw ArgumentError.value(vector.length, 'vector', 'Expected $dimensions dimensions for the current pipeline.');
    }

    final isNew = !_slots.contains(id);
    final needsGrowth = _slots.add(id);

    try {
      if (needsGrowth) {
        _index.resize(_slots.capacity);
      }
      if (!isNew) {
        // hnswlib's replace_deleted path does not check whether the label already exists,
        // so it would relabel a tombstone while the old slot stays live.
        // Free the label first so the upsert reuses one slot.
        // See [vector_slots_test.dart]
        _index.markDeleted(id);
      }
      _index.upsert(id, vector);
    } catch (_) {
      _invalidate();
      rethrow;
    }
  }

  /// Marks [id] as deleted. Search skips it immediately.
  void remove(int id) {
    _ensureOpen();
    if (!_slots.remove(id)) return;
    try {
      _index.markDeleted(id);
    } catch (_) {
      _invalidate();
      rethrow;
    }
  }

  /// Returns up to [k] live neighbours, closest first.
  ///
  /// Face ids in [exclude] are skipped. hnswlib has no per-query filter,
  /// so the query over-fetches by the number of excluded ids and filters afterward.
  List<VectorMatch> search(Float32List query, int k, {Set<int> exclude = const <int>{}}) {
    _ensureOpen();
    if (query.length != dimensions) {
      throw ArgumentError.value(query.length, 'query', 'Expected $dimensions dimensions for the current pipeline.');
    }
    if (k <= 0 || _slots.isEmpty) return const [];

    final fetch = math.min(math.min(_slots.liveCount, k + exclude.length), HnswLimits.maxSearchResults);

    final results = _index.search(query, k: fetch);
    final matches = <VectorMatch>[];
    for (final result in results) {
      if (exclude.contains(result.id)) continue;
      matches.add(VectorMatch(id: result.id, similarity: 1.0 - result.distance));
      if (matches.length >= k) break;
    }

    return matches;
  }

  /// Writes the envelope and hnswlib checkpoint to [file].
  ///
  /// The write goes through a temporary file so an interrupted save leaves the previous index intact.
  /// An empty index removes the file instead of writing a header with no graph.
  Future<void> save(File file) async {
    _ensureOpen();

    if (_slots.isEmpty) {
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {
        // Best effort; the next load rebuilds from SQLite.
      }
      return;
    }

    final ids = _slots.liveIds;
    final checkpoint = _index.checkpoint(expectedGeneration: _index.generation);

    final parent = file.parent;
    if (!await parent.exists()) {
      await parent.create(recursive: true);
    }

    final temporary = File('${file.path}.tmp');
    final sink = await temporary.open(mode: FileMode.write);
    try {
      await VectorIndexEnvelope.writeTo(
        sink,
        ids: ids,
        checkpoint: checkpoint,
        options: _options,
        elementCount: _slots.occupied,
      );
      await sink.flush();
    } finally {
      await sink.close();
    }

    try {
      await temporary.rename(file.path);
    } catch (_) {
      // Windows cannot rename over an existing file.
      if (await file.exists()) await file.delete();
      await temporary.rename(file.path);
    }
  }

  /// Loads a previously saved index.
  ///
  /// Throws [FormatException] when the file is corrupt, belongs to another
  /// pipeline or platform, has a different dimension, or does not match
  /// [expectedCount] and [expectedMaxFaceId].
  /// Callers should treat any failure as "rebuild from SQLite".
  static Future<VectorIndex> load(
    File file, {
    required String identity,
    required int dimensions,
    required int expectedCount,
    required int expectedMaxFaceId,
  }) async {
    final reader = await file.open();
    try {
      final envelope = await VectorIndexEnvelope.read(
        reader,
        identity: identity,
        dimensions: dimensions,
        expectedCount: expectedCount,
        expectedMaxFaceId: expectedMaxFaceId,
      );
      final ids = await envelope.readIds(reader);
      final checkpoint = await envelope.readCheckpoint(reader);

      final index = VectorIndex._(
        envelope.options(identity: identity, dimensions: dimensions),
        VectorSlots(
          capacity: envelope.elementCount + vectorIndexSlotHeadroom,
          occupied: envelope.elementCount,
          liveIds: ids,
        ),
      );

      try {
        if (checkpoint.isNotEmpty) {
          index._index.load(checkpoint, expectedGeneration: index._index.generation);
        }
        final nativeLive = index._index.stats.liveCount;
        if (nativeLive != envelope.count) {
          throw FormatException('Vector index face count mismatch ($nativeLive != ${envelope.count}).');
        }
        return index;
      } catch (error) {
        index.close();
        throw FormatException('Could not load native vector index: $error');
      }
    } finally {
      await reader.close();
    }
  }

  /// Releases the native index handle. Safe to call more than once.
  void close() => _invalidate();

  void _ensureOpen() {
    if (_closed) throw StateError('VectorIndex is closed');
  }

  /// Drops native state after a failed mutation so a tracker that no longer matches the graph can never be used again.
  /// Callers should rebuild from SQLite.
  void _invalidate() {
    if (_closed) return;
    _closed = true;
    _slots.clear();
    _index.close();
  }

  static int _nextCollection = 0;
  static final math.Random _nonce = math.Random();

  static String _uniqueCollectionName() {
    final isolate = Isolate.current.hashCode;
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final nonce = _nonce.nextInt(1 << 32).toRadixString(16);
    return 'phloreto-faces-$isolate-$stamp-$nonce-${_nextCollection++}';
  }
}
