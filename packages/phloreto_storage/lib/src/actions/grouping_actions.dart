import 'dart:collection';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:drift/drift.dart';

import '../constants.dart';
import '../embedding_codec.dart';
import '../models/models.dart';
import '../storage_db.dart';
import '../vector/vector_match.dart';
import 'person_actions.dart';
import 'settings_actions.dart';

/// Person assignments for newly detected faces, keyed by input index.
typedef PendingFaceAssignments = Map<int, int>;

/// Groups faces into people by embedding similarity.
///
/// [recluster] is a public action while [groupUnassignedFaces] is internal, used when adding new images.
mixin GroupingActions on StorageDatabaseBase, PersonActions, SettingsActions {
  /// Rebuilds automatic people from the stored embeddings.
  ///
  /// Pinned people keep their members, names and avatars.
  /// Every unpinned person is deleted, its faces become unassigned, and all unassigned faces are grouped again
  /// using the current recognition distance and `minFaces` values.
  /// This is the cluster-only settings path: it never reruns detection or embeddings.
  ///
  /// The whole rebuild runs in one transaction.
  Future<void> recluster() async {
    final now = clock.nowMillis();

    await transaction(() async {
      // The FK sets faces.person_id to NULL for deleted persons.
      await (delete(persons)..where((t) => t.isPinned.equals(false))).go();

      final rows = await (select(faces)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
      final storedFaces = [
        for (final row in rows) _GroupingFace(embedding: row.embedding, faceId: row.id, personId: row.personId),
      ];

      final assignments = await _assignFaces(
        storedFaces,
        excludedFaceIds: const <int>{},
        threshold: 1.0 - settings.recognition.maxDistance,
        minFaces: settings.recognition.minFaces,
        timestamp: now,
      );

      await _persistFaceAssignments(assignments, now);

      await assignMissingAvatars(now: now);
    });
  }

  /// Groups the faces in [detectedFacesWithPersonIds] that have no person yet.
  ///
  /// Returns [PendingFaceAssignments]: input index to person assigned during this call.
  ///
  /// Faces that already have a person are never moved.
  /// The search uses the HNSW index to retrieve a bounded set of nearest candidates,
  /// then re-ranks those candidates with the exact dot product.
  ///
  /// Existing unassigned faces from other images are settled when they are candidates of a new face,
  /// so a new face can still complete an older face's core-point neighbourhood.
  /// Their new assignments are written immediately.
  ///
  /// [excludedFaceIds] are the current image's old rows, which are about to be replaced by the new detections.
  Future<PendingFaceAssignments> groupUnassignedFaces({
    required List<(NewFace, int?)> detectedFacesWithPersonIds,
    required int timestamp,
    Set<int> excludedFaceIds = const <int>{},
  }) async {
    // Every face already inherited a person from a matching old face.
    if (detectedFacesWithPersonIds.every((face) => face.$2 != null)) return const <int, int>{};

    final pending = _GroupingFace.fromDetectedFaces(detectedFacesWithPersonIds);
    final assignments = await _assignFaces(
      pending,
      excludedFaceIds: excludedFaceIds,
      threshold: 1.0 - settings.recognition.maxDistance,
      minFaces: settings.recognition.minFaces,
      timestamp: timestamp,
    );

    await _persistFaceAssignments(assignments, timestamp);

    return {
      for (final face in pending)
        if (face.pendingIndex != null && !face.wasAssigned && face.personId != null) face.pendingIndex!: face.personId!,
    };
  }

  /// Walks the unassigned faces breadth-first until the worklist is empty.
  ///
  /// [faces] contains every face in this pass.
  /// Faces with a database id are stored candidates;
  /// faces without one are the current image's new detections and are compared directly.
  Future<List<_FaceAssignment>> _assignFaces(
    List<_GroupingFace> faces, {
    required Set<int> excludedFaceIds,
    required double threshold,
    required int minFaces,
    required int timestamp,
  }) async {
    final pendingFaces = <_GroupingFace>[
      for (final face in faces)
        if (face.faceId == null) face,
    ];
    final initialFaces = <_GroupingFace>[
      for (final face in faces)
        if (face.personId == null) face,
    ];

    final queuedSet = <_GroupingFace>{...initialFaces};
    final queue = Queue<_GroupingFace>()..addAll(initialFaces);
    final candidateCache = <int, _GroupingFace>{for (final face in faces) ?face.faceId: face};

    while (queue.isNotEmpty) {
      final face = queue.removeFirst();
      if (face.personId != null) continue;

      final neighbours = await _neighboursFor(
        face,
        pendingFaces: pendingFaces,
        candidateCache: candidateCache,
        excludedFaceIds: excludedFaceIds,
        threshold: threshold,
        minFaces: minFaces,
      );

      final nearest = _nearestPerson(face, neighbours);
      if (nearest != null) {
        face.personId = nearest.personId;
        continue;
      }

      final newPersonFaces = neighbours.where((other) => other.personId == null).toList();
      for (final other in newPersonFaces) {
        if (queuedSet.add(other)) queue.add(other);
      }

      // The face itself counts towards minFaces.
      newPersonFaces.add(face);
      if (newPersonFaces.length < minFaces) continue;

      final personId = await createAutomaticPerson(timestamp);
      for (final other in newPersonFaces) {
        other.personId = personId;
      }
    }

    return [
      for (final face in candidateCache.values)
        if (!face.wasAssigned && face.faceId != null && face.personId != null)
          (faceId: face.faceId!, personId: face.personId!),
    ];
  }

  Future<List<_GroupingFace>> _neighboursFor(
    _GroupingFace face, {
    required List<_GroupingFace> pendingFaces,
    required Map<int, _GroupingFace> candidateCache,
    required Set<int> excludedFaceIds,
    required double threshold,
    required int minFaces,
  }) async {
    final limit = math.max(defaultGroupingCandidateLimit, minFaces + 1);
    final exclude = face.faceId == null ? excludedFaceIds : {...excludedFaceIds, ?face.faceId};
    final matches = (await vectorIndexStore.search(
      face.vector,
      limit,
      exclude: exclude,
    )).where((match) => match.similarity >= threshold).toList(growable: false);

    await _updateCachedMapFromDB(matches: matches, cache: candidateCache);
    final neighbours = <_GroupingFace>[for (final match in matches) ?candidateCache[match.id]];

    // Faces from the current image are not in the index yet. Include the nearby ones directly.
    for (final other in pendingFaces) {
      if (identical(other, face)) continue;
      if (face.compareSimilarity(other) >= threshold) {
        neighbours.add(other);
      }
    }
    return neighbours;
  }

  Future<void> _updateCachedMapFromDB({
    required List<VectorMatch> matches,
    required Map<int, _GroupingFace> cache,
  }) async {
    final notCached = <int>[
      for (final match in matches)
        if (!cache.containsKey(match.id)) match.id,
    ];
    if (notCached.isNotEmpty) {
      final rows = (await (select(faces)..where((t) => t.id.isIn(notCached))).get());
      for (final row in rows) {
        cache[row.id] = _GroupingFace(embedding: row.embedding, faceId: row.id, personId: row.personId);
      }
    }
  }

  _GroupingFace? _nearestPerson(_GroupingFace face, List<_GroupingFace> neighbours) {
    _GroupingFace? nearest;
    var nearestSimilarity = double.negativeInfinity;
    for (final other in neighbours) {
      final personId = other.personId;
      if (personId == null) continue;

      final similarity = face.compareSimilarity(other);
      if (similarity > nearestSimilarity) {
        nearestSimilarity = similarity;
        nearest = other;
      }
    }
    return nearest;
  }

  /// Writes the given face assignments, one statement per person.
  Future<void> _persistFaceAssignments(List<_FaceAssignment> assignments, int timestamp) async {
    final facesByPerson = <int, List<int>>{};
    for (final assignment in assignments) {
      (facesByPerson[assignment.personId] ??= <int>[]).add(assignment.faceId);
    }

    for (final entry in facesByPerson.entries) {
      await (update(faces)..where((t) => t.id.isIn(entry.value))).write(
        FacesCompanion(personId: Value<int?>(entry.key), updatedAt: Value(timestamp)),
      );
    }
  }
}

typedef _FaceAssignment = ({int faceId, int personId});

/// One face being considered by the grouping algorithms.
class _GroupingFace {
  _GroupingFace({required Uint8List embedding, this.faceId, this.pendingIndex, this.personId})
    : wasAssigned = personId != null,
      vector = decodeEmbedding(embedding);

  final Float32List vector;
  final int? faceId;
  final int? pendingIndex;

  /// Whether the face already had a person before this grouping pass.
  final bool wasAssigned;
  int? personId;

  /// Cosine similarity of two faces, assuming normalised embeddings.
  double compareSimilarity(_GroupingFace other) {
    if (vector.length != other.vector.length) return double.negativeInfinity;
    var sum = 0.0;
    for (var i = 0; i < vector.length; i++) {
      sum += vector[i] * other.vector[i];
    }
    return sum;
  }

  static List<_GroupingFace> fromDetectedFaces(List<(NewFace, int?)> detectedFacesWithPersonIds) {
    return [
      for (var i = 0; i < detectedFacesWithPersonIds.length; i++)
        _GroupingFace(
          embedding: detectedFacesWithPersonIds[i].$1.embedding,
          pendingIndex: i,
          personId: detectedFacesWithPersonIds[i].$2,
        ),
    ];
  }
}
