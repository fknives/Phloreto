import 'package:drift/drift.dart';

import '../models/models.dart';
import '../row_to_model/rows.dart';
import '../storage_db.dart';
import '../storage_exception.dart';
import 'face_actions.dart';

mixin PersonActions on StorageDatabaseBase, FaceActions {
  JoinedSelectStatement<HasResultSet, dynamic> get _getPersonsQuery => select(persons).join([
    leftOuterJoin(faces, faces.id.equalsExp(persons.avatarFaceId)),
    leftOuterJoin(images, images.id.equalsExp(faces.imageId)),
  ]);

  Stream<List<Person>> watchPersons() {
    final query = _getPersonsQuery
      ..orderBy([
        OrderingTerm.asc(persons.name.isNull()),
        OrderingTerm.asc(persons.name.lower()),
        OrderingTerm.asc(persons.id),
      ]);

    return query.watch().map(
      (rows) => [
        for (final row in rows)
          personFromRow(
            row.readTable(persons),
            avatar: avatarFromFaceRow(row.readTableOrNull(faces), row.readTableOrNull(images)),
          ),
      ],
    );
  }

  Stream<Person?> watchPerson(int personId) {
    final query = _getPersonsQuery..where(persons.id.equals(personId));

    return query.watchSingleOrNull().map(
      (row) => row == null
          ? null
          : personFromRow(
              row.readTable(persons),
              avatar: avatarFromFaceRow(row.readTableOrNull(faces), row.readTableOrNull(images)),
            ),
    );
  }

  Future<Person?> personById(int personId) async {
    final query = _getPersonsQuery..where(persons.id.equals(personId));

    final row = await query.getSingleOrNull();
    if (row == null) return null;

    return personFromRow(
      row.readTable(persons),
      avatar: avatarFromFaceRow(row.readTableOrNull(faces), row.readTableOrNull(images)),
    );
  }

  Future<void> renamePerson(int personId, String? name) async {
    final normalized = _normalizeName(name);
    final ts = clock.nowMillis();
    await (update(persons)..where((t) => t.id.equals(personId))).write(
      PersonsCompanion(
        name: Value(normalized),
        isPinned: normalized == null ? const Value.absent() : const Value(true),
        updatedAt: Value(ts),
      ),
    );
  }

  Future<void> setPersonPinned(int personId, bool pinned) async {
    await (update(persons)..where((t) => t.id.equals(personId))).write(
      PersonsCompanion(isPinned: Value(pinned), updatedAt: Value(clock.nowMillis())),
    );
  }

  Future<void> setPersonAvatar(int personId, int? faceId) async {
    await transaction(() async {
      if (faceId != null) {
        final faceQuery = select(faces)..where((t) => t.id.equals(faceId) & t.personId.equals(personId));
        final row = await faceQuery.getSingleOrNull();
        if (row == null) {
          throw StorageException('Face $faceId does not belong to person $personId.');
        }
      }
      await (update(persons)..where((t) => t.id.equals(personId))).write(
        PersonsCompanion(avatarFaceId: Value<int?>(faceId), updatedAt: Value(clock.nowMillis())),
      );
    });
  }

  Future<void> mergePersons({required Iterable<int> sourcePersonIds, required int targetPersonId}) async {
    final sources = <int>[];
    for (final id in sourcePersonIds) {
      if (id == targetPersonId || sources.contains(id)) continue;
      sources.add(id);
    }
    if (sources.isEmpty) return;

    final ts = clock.nowMillis();

    await transaction(() async {
      final rows = await (select(persons)..where((t) => t.id.isIn([targetPersonId, ...sources]))).get();
      final byId = {for (final row in rows) row.id: row};
      final target = byId[targetPersonId];
      if (target == null) {
        throw StorageException('Cannot merge into person $targetPersonId: person not found.');
      }
      for (final sourceId in sources) {
        if (!byId.containsKey(sourceId)) {
          throw StorageException('Cannot merge person $sourceId into $targetPersonId: person not found.');
        }
      }

      String? inheritedName;
      int? inheritedAvatarFaceId;
      for (final sourceId in sources) {
        final source = byId[sourceId]!;
        inheritedName ??= source.name;
        inheritedAvatarFaceId ??= source.avatarFaceId;
      }

      await (update(faces)..where((t) => t.personId.isIn(sources))).write(
        FacesCompanion(personId: Value(targetPersonId), updatedAt: Value(ts)),
      );
      await (update(persons)..where((t) => t.id.equals(targetPersonId))).write(
        PersonsCompanion(
          name: Value<String?>(target.name ?? inheritedName),
          avatarFaceId: Value<int?>(target.avatarFaceId ?? inheritedAvatarFaceId),
          isPinned: const Value(true),
          updatedAt: Value(ts),
        ),
      );
      await (delete(persons)..where((t) => t.id.isIn(sources))).go();
    });
  }

  /// Assigns [faceId] to [personId], moving it away from any previous person.
  ///
  /// The target is pinned so a later [recluster] keeps the assignment.
  /// The face keeps its id and embedding, so the vector index does not need to change.
  Future<void> assignFaceToPerson(int faceId, int personId) {
    final ts = clock.nowMillis();

    return transaction(() async {
      final pinned = await (update(persons)..where((t) => t.id.equals(personId))).write(
        PersonsCompanion(isPinned: const Value(true), updatedAt: Value(ts)),
      );
      if (pinned == 0) {
        throw StorageException('Cannot assign face $faceId: person $personId not found.');
      }

      final moveStatement = update(faces)..where((t) => t.id.equals(faceId));
      final moved = await moveStatement.write(FacesCompanion(personId: Value(personId), updatedAt: Value(ts)));
      if (moved == 0) {
        throw StorageException('Cannot assign face $faceId: face not found.');
      }

      // An avatar is not a foreign key, so drop a stale reference left by the face's previous owner.
      final cleanAvatarStatement = update(persons)
        ..where((t) => t.avatarFaceId.equals(faceId) & t.id.isNotValue(personId));
      await cleanAvatarStatement.write(PersonsCompanion(avatarFaceId: const Value<int?>(null)));

      await assignMissingAvatars(now: ts);
    });
  }

  /// Creates a named, pinned person and assigns exactly [faceId] to it.
  ///
  /// This bypasses embedding similarity and `minFaces`,
  /// so it works for a face whose embedding has no match. The face becomes the person's avatar.
  Future<Person> createPersonForFace(int faceId, {required String name}) async {
    final normalized = _normalizeName(name)!;
    final ts = clock.nowMillis();

    final personId = await transaction(() async {
      // Clear the previous owner before the insert adds the target's own avatar.
      final cleanAvatarStatement = update(persons)..where((t) => t.avatarFaceId.equals(faceId));
      await cleanAvatarStatement.write(PersonsCompanion(avatarFaceId: const Value<int?>(null)));

      final id = await into(persons).insert(
        PersonsCompanion.insert(
          name: Value(normalized),
          avatarFaceId: Value(faceId),
          isPinned: const Value(true),
          createdAt: ts,
          updatedAt: ts,
        ),
      );

      final moveStatement = update(faces)..where((t) => t.id.equals(faceId));
      final moved = await moveStatement.write(FacesCompanion(personId: Value(id), updatedAt: Value(ts)));
      if (moved == 0) {
        throw StorageException('Cannot create a person for face $faceId: face not found.');
      }

      return id;
    });

    final person = await personById(personId);
    if (person == null) {
      throw StorageException('Created person $personId could not be read back.');
    }
    return person;
  }

  Future<List<StoredImage>> imageNeighboursForPerson(
    int personId,
    String relativePath, {
    ImageSortOrder order = ImageSortOrder.name,
  }) async {
    final rows = await _imagesForPersonQuery(personId, order).get();
    final images = await _storedImagesForPerson(rows);
    final index = images.indexWhere((image) => image.relativePath == relativePath);
    if (index < 0) return const [];

    final start = index > 0 ? index - 1 : 0;
    final end = index + 2 < images.length ? index + 2 : images.length;
    return images.sublist(start, end);
  }

  Stream<List<StoredImage>> watchImagesForPerson(int personId, {ImageSortOrder order = ImageSortOrder.name}) {
    return _imagesForPersonQuery(personId, order).watch().asyncMap(_storedImagesForPerson);
  }

  JoinedSelectStatement<HasResultSet, dynamic> _imagesForPersonQuery(int personId, ImageSortOrder order) {
    return select(images).join([innerJoin(faces, faces.imageId.equalsExp(images.id))])
      ..where(faces.personId.equals(personId))
      ..groupBy([images.id])
      ..orderBy(_imageOrderTerms(order));
  }

  List<OrderingTerm> _imageOrderTerms(ImageSortOrder order) {
    final byPath = [OrderingTerm.asc(images.relativePath.lower()), OrderingTerm.asc(images.relativePath)];
    return switch (order) {
      ImageSortOrder.name => byPath,
      ImageSortOrder.newest => [OrderingTerm.desc(images.mtimeMs), ...byPath],
      ImageSortOrder.oldest => [OrderingTerm.asc(images.mtimeMs), ...byPath],
    };
  }

  Future<List<StoredImage>> _storedImagesForPerson(List<TypedResult> rows) async {
    if (rows.isEmpty) return const [];

    final imageRows = [for (final row in rows) row.readTable(images)];
    final counts = await faceCountsForImages(imageRows.map((image) => image.id));
    return [for (final image in imageRows) storedImageFromRow(image, faceCount: counts[image.id] ?? 0)];
  }

  /// Creates an unnamed person used by automatic grouping.
  Future<int> createAutomaticPerson(int now) {
    return into(persons).insert(PersonsCompanion.insert(createdAt: now, updatedAt: now));
  }

  /// Gives every person without an avatar their highest-scoring face.
  ///
  /// Returns the number of people updated.
  Future<int> assignMissingAvatars({int? now}) {
    return customUpdate(
      '''
      UPDATE persons
         SET avatar_face_id = (
               SELECT f.id
                 FROM faces f
                WHERE f.person_id = persons.id
                ORDER BY f.score DESC, f.id ASC
                LIMIT 1
             ),
             updated_at = ?
       WHERE avatar_face_id IS NULL
         AND EXISTS (
               SELECT 1
                 FROM faces f
                WHERE f.person_id = persons.id
             )
      ''',
      variables: [Variable<int>(now ?? clock.nowMillis())],
      updates: {persons},
    );
  }

  static String? _normalizeName(String? name) {
    if (name == null) return null;
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(name, 'name', 'A person name cannot be empty.');
    }
    return trimmed;
  }
}
