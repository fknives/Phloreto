import 'dart:typed_data';

/// Encodes a float vector as little-endian float32 bytes.
///
/// Face embedding vectors are L2-normalised before they reach the storage.
Uint8List encodeEmbedding(Float32List vector) {
  final data = ByteData(vector.length * 4);
  for (var i = 0; i < vector.length; i++) {
    data.setFloat32(i * 4, vector[i], Endian.little);
  }
  return data.buffer.asUint8List();
}

/// Decodes little-endian float32 bytes into a vector.
Float32List decodeEmbedding(Uint8List bytes) {
  if (bytes.length % 4 != 0) {
    throw ArgumentError.value(bytes.length, 'bytes', 'Embedding length must be a multiple of 4.');
  }
  final data = ByteData.sublistView(bytes);
  final vector = Float32List(bytes.length ~/ 4);
  for (var i = 0; i < vector.length; i++) {
    vector[i] = data.getFloat32(i * 4, Endian.little);
  }
  return vector;
}

/// Dot product of two little-endian float32 vectors.
///
/// Embeddings are L2-normalised, so this is also the cosine similarity.
double dotProduct(Uint8List a, Uint8List b) {
  if (a.length != b.length) return 0;
  final left = decodeEmbedding(a);
  final right = decodeEmbedding(b);
  var sum = 0.0;
  for (var i = 0; i < left.length; i++) {
    sum += left[i] * right[i];
  }
  return sum;
}
