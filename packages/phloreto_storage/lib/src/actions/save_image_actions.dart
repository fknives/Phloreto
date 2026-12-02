import 'package:drift/drift.dart';

import '../embedding_codec.dart';
import '../models/models.dart';
import '../storage_db.dart';
import 'face_actions.dart';
import 'grouping_actions.dart';
import 'image_actions.dart';
import 'person_actions.dart';
import 'settings_actions.dart';

typedef _FaceReplacement = ({List<int> deletedFaceIds, List<(int, Uint8List)> addedFaces});

mixin SaveImageActions
    on StorageDatabaseBase, ImageActions, FaceActions, PersonActions, GroupingActions, SettingsActions {
  /// Stores one detection/embedding pass for [relativePath].
  ///
  /// Existing faces are matched to new detections by embedding,
  /// then updated in place so their ids, people and avatars survive a rescan.
  /// SQLite is authoritative. The vector index is updated only after the transaction commits.
  Future<StoredImage> saveImageResult({
    required String relativePath,
    required int width,
    required int height,
    required int sizeBytes,
    required int mtimeMs,
    required List<NewFace> detectedFaces,
    String? error,
  }) async {
    final timestamp = clock.nowMillis();

    final saved = await transaction(() async {
      final image = await _insertOrUpdateImage(
        width: width,
        height: height,
        error: error,
        mtimeMs: mtimeMs,
        relativePath: relativePath,
        sizeBytes: sizeBytes,
        timestamp: timestamp,
      );
      if (error != null) {
        return (imageId: image.id, removedFaceIds: const <int>[], addedFaces: const <(int, Uint8List)>[]);
      }

      final oldFaces = await faceRowsForImageId(image.id);
      final matches = _matchDetectionsToOldFaces(
        detectedFaces: detectedFaces,
        oldFaces: oldFaces,
        threshold: 1.0 - settings.recognition.maxDistance,
      );
      final assignments = await groupUnassignedFaces(
        detectedFacesWithPersonIds: [for (final (face, oldFace) in matches) (face, oldFace?.personId)],
        timestamp: timestamp,
        excludedFaceIds: {for (final face in oldFaces) face.id},
      );

      final replacement = await _replaceFaces(
        imageId: image.id,
        matches: matches,
        assignments: assignments,
        oldFaces: oldFaces,
        timestamp: timestamp,
      );

      await _markImageProcessed(image.id, timestamp);
      await assignMissingAvatars(now: timestamp);

      return (imageId: image.id, removedFaceIds: replacement.deletedFaceIds, addedFaces: replacement.addedFaces);
    });

    await _syncFaceIndex(removedFaceIds: saved.removedFaceIds, addedFaces: saved.addedFaces);

    return (await imageById(saved.imageId))!;
  }

  /// Matches each detection to the most similar old row of the same image.
  ///
  /// Each old row can be claimed once. Unmatched detections get `null`.
  List<(NewFace, FaceRow?)> _matchDetectionsToOldFaces({
    required List<NewFace> detectedFaces,
    required List<FaceRow> oldFaces,
    required double threshold,
  }) {
    final claimedOldIds = <int>{};
    final matches = <(NewFace, FaceRow?)>[];

    for (final detectedFace in detectedFaces) {
      FaceRow? best;
      var bestSimilarity = threshold;
      for (final old in oldFaces) {
        if (claimedOldIds.contains(old.id)) continue;
        final similarity = dotProduct(detectedFace.embedding, old.embedding);
        if (similarity < bestSimilarity) continue;
        bestSimilarity = similarity;
        best = old;
      }
      if (best != null) claimedOldIds.add(best.id);
      matches.add((detectedFace, best));
    }

    return matches;
  }

  /// Deletes unmatched old faces and writes the current image's detections.
  Future<_FaceReplacement> _replaceFaces({
    required int imageId,
    required List<(NewFace, FaceRow?)> matches,
    required Map<int, int> assignments,
    required List<FaceRow> oldFaces,
    required int timestamp,
  }) async {
    final matchedOldIds = <int>{
      for (final (_, oldFace) in matches)
        if (oldFace != null) oldFace.id,
    };
    final deletedFaceIds = [
      for (final face in oldFaces)
        if (!matchedOldIds.contains(face.id)) face.id,
    ];

    if (deletedFaceIds.isNotEmpty) {
      await (update(persons)..where((t) => t.avatarFaceId.isIn(deletedFaceIds))).write(
        PersonsCompanion(avatarFaceId: const Value<int?>(null), updatedAt: Value(timestamp)),
      );
      await (delete(faces)..where((t) => t.id.isIn(deletedFaceIds))).go();
    }

    final addedFaces = <(int, Uint8List)>[];
    for (var detectionIndex = 0; detectionIndex < matches.length; detectionIndex++) {
      final (face, oldFace) = matches[detectionIndex];
      final row = await _insertOrUpdateFace(
        oldFaceId: oldFace?.id,
        imageId: imageId,
        face: face,
        timestamp: timestamp,
        personId: oldFace?.personId ?? assignments[detectionIndex],
      );
      addedFaces.add((row.id, face.embedding));
    }

    return (deletedFaceIds: deletedFaceIds, addedFaces: addedFaces);
  }

  Future<void> _markImageProcessed(int imageId, int timestamp) async {
    await (update(images)..where((t) => t.id.equals(imageId))).write(ImagesCompanion(processedAt: Value(timestamp)));
  }

  /// Keeps the derived HNSW index in sync after SQLite commits.
  Future<void> _syncFaceIndex({required List<int> removedFaceIds, required List<(int, Uint8List)> addedFaces}) async {
    if (removedFaceIds.isEmpty && addedFaces.isEmpty) return;

    try {
      await vectorIndexStore.remove(removedFaceIds);
      await vectorIndexStore.add(addedFaces);
    } catch (_) {
      // SQLite is authoritative. Drop the derived index and rebuild it later.
      await vectorIndexStore.invalidate();
    }
  }

  Future<FaceRow> _insertOrUpdateFace({
    required int? oldFaceId,
    required int imageId,
    required NewFace face,
    required int timestamp,
    required int? personId,
  }) => into(faces).insertReturning(
    FacesCompanion.insert(
      id: oldFaceId == null ? const Value.absent() : Value(oldFaceId),
      imageId: imageId,
      x1: face.box.x1,
      y1: face.box.y1,
      x2: face.box.x2,
      y2: face.box.y2,
      score: face.score,
      embedding: face.embedding,
      personId: Value<int?>(personId),
      createdAt: timestamp,
      updatedAt: timestamp,
    ),
    onConflict: DoUpdate(
      (_) => FacesCompanion(
        x1: Value(face.box.x1),
        y1: Value(face.box.y1),
        x2: Value(face.box.x2),
        y2: Value(face.box.y2),
        score: Value(face.score),
        embedding: Value(face.embedding),
        personId: Value<int?>(personId),
        updatedAt: Value(timestamp),
      ),
      target: [faces.id],
    ),
  );

  Future<ImageRow> _insertOrUpdateImage({
    required String relativePath,
    required int width,
    required int height,
    required int sizeBytes,
    required int mtimeMs,
    required String? error,
    required int timestamp,
  }) => into(images).insertReturning(
    ImagesCompanion.insert(
      relativePath: relativePath,
      width: width,
      height: height,
      sizeBytes: sizeBytes,
      mtimeMs: mtimeMs,
      lastSeenAt: timestamp,
      missingAt: const Value<int?>(null),
      error: Value(error),
    ),
    onConflict: DoUpdate(
      (_) => ImagesCompanion(
        width: Value(width),
        height: Value(height),
        sizeBytes: Value(sizeBytes),
        mtimeMs: Value(mtimeMs),
        lastSeenAt: Value(timestamp),
        missingAt: const Value<int?>(null),
        error: Value(error),
      ),
      target: [images.relativePath],
    ),
  );
}
