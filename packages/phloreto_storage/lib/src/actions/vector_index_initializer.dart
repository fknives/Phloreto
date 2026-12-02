import 'dart:io';

import 'package:drift/drift.dart';

import '../constants.dart';
import '../embedding_codec.dart';
import '../models/models.dart';
import '../storage_db.dart';
import '../vector/vector_index.dart';
import '../vector/vector_index_store.dart';
import 'settings_actions.dart';

/// Binds the [VectorIndexStore] to the database and settings when the storage opens.
///
/// The store owns the lazy future.
/// This mixin supplies the factory that loads the persisted index or rebuilds it from SQLite.
mixin VectorIndexInitializer on StorageDatabaseBase, SettingsActions {
  @override
  Future<void> initialize({
    required PipelineIdentity pipeline,
    required RecognitionSettings recognition,
    required String clusterAlgorithm,
  }) async {
    await super.initialize(pipeline: pipeline, recognition: recognition, clusterAlgorithm: clusterAlgorithm);
    vectorIndexStore.initialize(() async => await _loadVectorIndex() ?? _createAndSaveVectorIndex());
  }

  Future<VectorIndex?> _loadVectorIndex() async {
    final stats = await _faceStats();
    final dimensions = settings.pipeline.embeddingDim;
    final identity = _indexIdentity();
    final path = vectorIndexStore.indexPath;

    if (path.isNotEmpty) {
      final file = File(path);
      if (await file.exists()) {
        try {
          return await VectorIndex.load(
            file,
            identity: identity,
            dimensions: dimensions,
            expectedCount: stats.count,
            expectedMaxFaceId: stats.maxFaceId,
          );
        } catch (_) {
          try {
            await file.delete();
          } catch (_) {
            // Rebuilding below will overwrite it.
          }
        }
      }
    }
    return null;
  }

  Future<VectorIndex> _createAndSaveVectorIndex() async {
    final stats = await _faceStats();
    final dimensions = settings.pipeline.embeddingDim;
    final identity = _indexIdentity();
    final path = vectorIndexStore.indexPath;

    final index = VectorIndex(
      options: VectorIndexOptions(identity: identity, dimensions: dimensions),
      maxElements: stats.count + vectorIndexSlotHeadroom,
    );

    try {
      final rows = await _loadFaceVectors();
      for (final (id, embedding) in rows) {
        index.add(id, decodeEmbedding(embedding));
      }

      if (path.isNotEmpty) {
        try {
          await index.save(File(path));
        } catch (_) {
          // The in-memory index is still usable; persistence is best effort.
        }
      }
      return index;
    } catch (_) {
      index.close();
      rethrow;
    }
  }

  String _indexIdentity() {
    final pipeline = settings.pipeline;
    return [
      'v${VectorIndex.formatVersion}',
      pipeline.detectorModel,
      pipeline.detectorVersion,
      pipeline.recognizerModel,
      pipeline.recognizerVersion,
      pipeline.embeddingDim,
      pipeline.alignVersion,
    ].join('|');
  }

  Future<({int count, int maxFaceId})> _faceStats() async {
    final count = faces.id.count();
    final maxId = faces.id.max();
    final query = selectOnly(faces)..addColumns([count, maxId]);
    final row = await query.getSingle();
    return (count: row.read(count) ?? 0, maxFaceId: row.read(maxId) ?? -1);
  }

  Future<List<(int, Uint8List)>> _loadFaceVectors() async {
    final rows = await (select(faces)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
    return [for (final row in rows) (row.id, row.embedding)];
  }
}
