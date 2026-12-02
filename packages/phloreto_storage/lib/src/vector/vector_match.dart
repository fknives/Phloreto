/// One nearest-neighbour result from [VectorIndex.search].
///
/// Embeddings are expected to be L2-normalised before they reach the storage package,
/// so the similarity is the cosine similarity of the two vectors.
class VectorMatch {
  const VectorMatch({required this.id, required this.similarity});

  /// Face id stored as the HNSW row id.
  final int id;

  /// Cosine similarity, in `[-1, 1]` for normalised embeddings.
  final double similarity;

  @override
  String toString() => 'VectorMatch(id: $id, similarity: $similarity)';
}
