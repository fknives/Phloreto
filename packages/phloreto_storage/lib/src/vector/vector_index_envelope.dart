import 'dart:convert';
import 'dart:ffi' as ffi;
import 'dart:io';
import 'dart:typed_data';

import 'package:dart_hnsw/dart_hnsw.dart';

import 'vector_index_options.dart';

/// The Phloreto envelope wrapped around an hnswlib checkpoint.
///
/// Layout:
/// a fixed 60-byte header,
/// the pipeline identity and platform ABI strings,
/// the live face id table,
/// then the native checkpoint bytes.
///
/// Reading validates every field against the current pipeline before the checkpoint is used,
/// so a stale or foreign file rebuilds from SQLite instead of loading the wrong graph.
class VectorIndexEnvelope {
  VectorIndexEnvelope._({
    required this.count,
    required this.elementCount,
    required this.maxFaceId,
    required this.connectivity,
    required this.efConstruction,
    required this.efSearch,
    required this.idTableBytes,
    required this.checkpointBytes,
  });

  static const int formatVersion = 2;
  static const int headerSize = 60;
  static const int _magic = 0x50485658; // 'PHVX'
  static const int _allowReplaceDeleted = 1;

  /// Platform ABI tag. hnswlib checkpoints use native `size_t` fields.
  static String get abiTag => ffi.Abi.current().toString();

  /// Number of live face ids.
  final int count;

  /// Allocated native slots, including tombstones.
  final int elementCount;

  /// Highest live face id, or -1 when [count] is 0.
  final int maxFaceId;

  final int connectivity;
  final int efConstruction;
  final int efSearch;

  /// Bytes occupied by the id table.
  final int idTableBytes;

  /// Bytes occupied by the checkpoint.
  final int checkpointBytes;

  /// Index parameters restored from the envelope.
  VectorIndexOptions options({required String identity, required int dimensions}) => VectorIndexOptions(
    identity: identity,
    dimensions: dimensions,
    connectivity: connectivity,
    efConstruction: efConstruction,
    efSearch: efSearch,
  );

  /// Reads and validates the envelope, leaving [reader] at the id table.
  ///
  /// Throws [FormatException] when the file is corrupt,
  /// belongs to another pipeline or platform, or does not match the expected face set.
  static Future<VectorIndexEnvelope> read(
    RandomAccessFile reader, {
    required String identity,
    required int dimensions,
    required int expectedCount,
    required int expectedMaxFaceId,
  }) async {
    final header = ByteData.sublistView(await _readExact(reader, headerSize));
    var offset = 0;

    final magic = header.getUint32(offset, Endian.little);
    offset += 4;
    if (magic != _magic) {
      throw const FormatException('Not a Phloreto vector index.');
    }

    final version = header.getInt32(offset, Endian.little);
    offset += 4;
    if (version != formatVersion) {
      throw FormatException('Unsupported vector index version $version.');
    }

    final storedDimensions = header.getInt32(offset, Endian.little);
    offset += 4;
    final count = header.getInt32(offset, Endian.little);
    offset += 4;
    final elementCount = header.getInt32(offset, Endian.little);
    offset += 4;
    final maxFaceId = header.getInt64(offset, Endian.little);
    offset += 8;
    final connectivity = header.getInt32(offset, Endian.little);
    offset += 4;
    final efConstruction = header.getInt32(offset, Endian.little);
    offset += 4;
    final efSearch = header.getInt32(offset, Endian.little);
    offset += 4;
    final allowReplaceDeleted = header.getInt32(offset, Endian.little);
    offset += 4;
    final identityLength = header.getInt32(offset, Endian.little);
    offset += 4;
    final abiLength = header.getInt32(offset, Endian.little);
    offset += 4;
    final idTableBytes = header.getInt32(offset, Endian.little);
    offset += 4;
    final checkpointBytes = header.getInt32(offset, Endian.little);

    if (storedDimensions != dimensions) {
      throw FormatException('Vector index dimensions changed ($storedDimensions != $dimensions).');
    }
    if (count < 0 || count != expectedCount) {
      throw FormatException('Vector index is stale ($count faces, expected $expectedCount).');
    }
    if (elementCount < count || elementCount > HnswLimits.maxElements) {
      throw const FormatException('Invalid vector index element count.');
    }
    if (maxFaceId != expectedMaxFaceId) {
      throw FormatException('Vector index is stale (max face id $maxFaceId, expected $expectedMaxFaceId).');
    }
    if (connectivity < HnswLimits.minM ||
        connectivity > HnswLimits.maxM ||
        efConstruction < 1 ||
        efConstruction > HnswLimits.maxEf ||
        efSearch < 1 ||
        efSearch > HnswLimits.maxEf ||
        allowReplaceDeleted != _allowReplaceDeleted) {
      throw const FormatException('Invalid vector index parameters.');
    }
    if (identityLength < 0 || identityLength > 4096) {
      throw const FormatException('Invalid vector index identity.');
    }
    if (abiLength < 0 || abiLength > 256) {
      throw const FormatException('Invalid vector index ABI.');
    }
    if (idTableBytes != count * 8) {
      throw const FormatException('Invalid vector index id table.');
    }
    if (checkpointBytes < 0 || checkpointBytes > HnswLimits.maxCheckpointBytes) {
      throw const FormatException('Invalid vector index checkpoint size.');
    }

    final storedIdentity = utf8.decode(await _readExact(reader, identityLength));
    if (storedIdentity != identity) {
      throw const FormatException('Vector index belongs to another pipeline.');
    }
    final storedAbi = utf8.decode(await _readExact(reader, abiLength));
    if (storedAbi != abiTag) {
      throw const FormatException('Vector index belongs to another platform ABI.');
    }

    return VectorIndexEnvelope._(
      count: count,
      elementCount: elementCount,
      maxFaceId: maxFaceId,
      connectivity: connectivity,
      efConstruction: efConstruction,
      efSearch: efSearch,
      idTableBytes: idTableBytes,
      checkpointBytes: checkpointBytes,
    );
  }

  /// Reads and validates the live face id table.
  Future<Set<int>> readIds(RandomAccessFile reader) async {
    final ids = <int>{};
    if (idTableBytes > 0) {
      final bytes = ByteData.sublistView(await _readExact(reader, idTableBytes));
      for (var i = 0; i < count; i++) {
        ids.add(bytes.getInt64(i * 8, Endian.little));
      }
    }

    if (ids.length != count) {
      throw const FormatException('Duplicate face ids in vector index.');
    }
    if (ids.isEmpty) {
      if (maxFaceId != -1) {
        throw const FormatException('Vector index has no ids but a highest face id.');
      }
    } else {
      var highest = -1;
      for (final id in ids) {
        if (id > highest) highest = id;
      }
      if (highest != maxFaceId) {
        throw const FormatException('Vector index id table does not match its highest face id.');
      }
    }

    return ids;
  }

  /// Reads the native checkpoint and rejects trailing data.
  Future<Uint8List> readCheckpoint(RandomAccessFile reader) async {
    final checkpoint = checkpointBytes == 0 ? Uint8List(0) : await _readExact(reader, checkpointBytes);
    if (await reader.position() != await reader.length()) {
      throw const FormatException('Unexpected data after the vector index checkpoint.');
    }
    return checkpoint;
  }

  /// Writes the envelope, the live face ids and the native checkpoint to [sink].
  ///
  /// [ids] must be sorted ascending and non-empty; the last id is stored as the highest face id.
  static Future<void> writeTo(
    RandomAccessFile sink, {
    required List<int> ids,
    required Uint8List checkpoint,
    required VectorIndexOptions options,
    required int elementCount,
  }) async {
    final identityBytes = utf8.encode(options.identity);
    final abiBytes = utf8.encode(abiTag);
    final idBytes = ByteData(ids.length * 8);
    for (var i = 0; i < ids.length; i++) {
      idBytes.setInt64(i * 8, ids[i], Endian.little);
    }

    final header = ByteData(headerSize);
    var offset = 0;

    header.setUint32(offset, _magic, Endian.little);
    offset += 4;
    header.setInt32(offset, formatVersion, Endian.little);
    offset += 4;
    header.setInt32(offset, options.dimensions, Endian.little);
    offset += 4;
    header.setInt32(offset, ids.length, Endian.little);
    offset += 4;
    header.setInt32(offset, elementCount, Endian.little);
    offset += 4;
    header.setInt64(offset, ids.last, Endian.little);
    offset += 8;
    header.setInt32(offset, options.connectivity, Endian.little);
    offset += 4;
    header.setInt32(offset, options.efConstruction, Endian.little);
    offset += 4;
    header.setInt32(offset, options.efSearch, Endian.little);
    offset += 4;
    header.setInt32(offset, _allowReplaceDeleted, Endian.little);
    offset += 4;
    header.setInt32(offset, identityBytes.length, Endian.little);
    offset += 4;
    header.setInt32(offset, abiBytes.length, Endian.little);
    offset += 4;
    header.setInt32(offset, idBytes.lengthInBytes, Endian.little);
    offset += 4;
    header.setInt32(offset, checkpoint.length, Endian.little);

    await sink.writeFrom(header.buffer.asUint8List());
    await sink.writeFrom(identityBytes);
    await sink.writeFrom(abiBytes);
    await sink.writeFrom(idBytes.buffer.asUint8List());
    await sink.writeFrom(checkpoint);
  }

  static Future<Uint8List> _readExact(RandomAccessFile file, int count) async {
    final bytes = Uint8List(count);
    var offset = 0;
    while (offset < count) {
      final chunk = await file.read(count - offset);
      if (chunk.isEmpty) {
        throw const FormatException('Unexpected end of vector index file.');
      }
      bytes.setRange(offset, offset + chunk.length, chunk);
      offset += chunk.length;
    }
    return bytes;
  }
}
