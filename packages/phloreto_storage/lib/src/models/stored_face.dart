import 'dart:typed_data';

import '../embedding_codec.dart';
import 'box_on_image.dart';
import 'person.dart';

/// A face exposed to the UI.
///
/// Embeddings are an internal storage detail and are intentionally not part of this model.
class StoredFace {
  const StoredFace({
    required this.id,
    required this.imageId,
    required this.box,
    required this.score,
    required this.createdAt,
    required this.updatedAt,
    this.person,
  });

  final int id;
  final int imageId;
  final BoxOnImage box;
  final double score;

  /// Person data associated with this face, when it belongs to one.
  final Person? person;

  /// Person id when this face is assigned, otherwise null.
  int? get personId => person?.id;

  final int createdAt;
  final int updatedAt;

  StoredFace withPerson(Person? person) {
    return StoredFace(
      id: id,
      imageId: imageId,
      box: box,
      score: score,
      person: person,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  @override
  String toString() => 'StoredFace($id, image: $imageId, person: ${person?.id}, score: $score)';
}

/// A face about to be inserted for an image.
class NewFace {
  NewFace({required this.box, required this.score, required this.embedding})
    : assert(embedding.isNotEmpty, 'embedding must not be empty'),
      assert(embedding.length % 4 == 0, 'embedding length must be a multiple of 4');

  factory NewFace.fromVector({required BoxOnImage box, required double score, required Float32List vector}) {
    return NewFace(box: box, score: score, embedding: encodeEmbedding(vector));
  }

  final BoxOnImage box;
  final double score;
  final Uint8List embedding;
}
