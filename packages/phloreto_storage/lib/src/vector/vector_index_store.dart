import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../constants.dart';
import '../embedding_codec.dart';
import 'vector_index.dart';
import 'vector_match.dart';

/// Loads or rebuilds the index.
typedef VectorIndexFactory = Future<VectorIndex> Function();

/// Owns the rebuildable HNSW index used by face grouping.
///
/// The store is only a lazy future around a [VectorIndexFactory].
/// The factory decides whether to load the persisted index or rebuild it from SQLite.
class VectorIndexStore {
  VectorIndexStore({required this.dataDirectory});

  /// The `.phloreto` directory that holds the persisted index.
  ///
  /// An empty value disables persistence, which is used by in-memory tests.
  final String dataDirectory;

  VectorIndexFactory? _factory;
  Future<VectorIndex>? _indexFuture;

  late final String indexPath = dataDirectory.isEmpty ? '' : p.join(dataDirectory, vectorIndexFileName);

  /// Initializes the VectorIndexStore; from this point it should be usable.
  ///
  /// Note. first action uses the [factory]; so loading is lazy
  void initialize(VectorIndexFactory factory) {
    _factory = factory;
    _indexFuture = null;
  }

  /// Returns the loaded index, creating it from the factory on first use.
  Future<VectorIndex> _index() async {
    final factory = _factory;
    if (factory == null) throw StateError('VectorIndexStore is not initialized. Call initialize first.');

    final future = _indexFuture ?? Future<VectorIndex>.sync(factory);
    _indexFuture = future;
    return future;
  }

  /// Searches for the closest face ids.
  ///
  /// [limit] is an upper bound; the search returns at most the number of live vectors. Face ids in [exclude] are skipped.
  Future<List<VectorMatch>> search(Float32List query, int limit, {Set<int> exclude = const <int>{}}) async {
    final vectorIndex = await _index();
    return vectorIndex.search(query, limit, exclude: exclude);
  }

  /// Adds newly inserted faces.
  Future<void> add(Iterable<(int, Uint8List)> faces) async {
    final vectorIndex = await _index();
    for (final (id, embedding) in faces) {
      vectorIndex.add(id, decodeEmbedding(embedding));
    }
  }

  /// Removes faces that were deleted or replaced in SQLite.
  Future<void> remove(Iterable<int> faceIds) async {
    final vectorIndex = await _index();
    for (final id in faceIds) {
      vectorIndex.remove(id);
    }
  }

  /// Persists the loaded index next to the database.
  /// Best effort: a failed save only means the next open rebuilds from SQLite.
  Future<void> save() async {
    final future = _indexFuture;
    if (future == null) return;

    final path = indexPath;
    if (path.isEmpty) return;

    final vectorIndex = await future;
    await vectorIndex.save(File(path));
  }

  /// Releases the native index handle.
  Future<void> close() async {
    final future = _indexFuture;
    if (future == null) {
      return;
    }
    _indexFuture = null;
    try {
      final vectorIndex = await future;
      vectorIndex.close();
    } catch (_) {
      // Already failed to load.
    }
  }

  /// Discards the in-memory index and removes the persisted file.
  ///
  /// The next [_index] call starts a fresh load through the factory.
  Future<void> invalidate() async {
    await close();

    final path = indexPath;
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Leaving a stale file is harmless: validation rejects it on load.
    }
  }
}
