import 'package:drift/drift.dart';

import '../models/models.dart';
import '../row_to_model/rows.dart';
import '../storage_db.dart';

mixin FaceActions on StorageDatabaseBase {
  Future<List<FaceRow>> faceRowsForImageId(int imageId) async {
    return await (select(faces)
          ..where((t) => t.imageId.equals(imageId))
          ..orderBy([(t) => OrderingTerm.desc(t.score), (t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  Stream<List<StoredFace>> watchFacesForImage(String relativePath) {
    final avatarFace = alias(faces, 'avatar_face');
    final avatarImage = alias(images, 'avatar_image');

    final joined = select(faces).join([
      innerJoin(images, images.id.equalsExp(faces.imageId)),
      leftOuterJoin(persons, persons.id.equalsExp(faces.personId)),
      leftOuterJoin(avatarFace, avatarFace.id.equalsExp(persons.avatarFaceId)),
      leftOuterJoin(avatarImage, avatarImage.id.equalsExp(avatarFace.imageId)),
    ]);

    // Named people first, then unnamed people, then unassigned faces.
    // Keep score/id as the stable order inside each group.
    const faceGroup = CustomExpression<int>(
      'CASE WHEN persons.id IS NULL THEN 2 WHEN persons.name IS NULL THEN 1 ELSE 0 END',
    );
    final query = joined
      ..where(images.relativePath.equals(relativePath))
      ..orderBy([OrderingTerm.asc(faceGroup), OrderingTerm.desc(faces.score), OrderingTerm.asc(faces.id)]);

    return query.watch().map(
      (rows) => [
        for (final row in rows)
          storedFaceFromRow(
            row.readTable(faces),
            person: _personFromJoinedRow(
              row.readTableOrNull(persons),
              row.readTableOrNull(avatarFace),
              row.readTableOrNull(avatarImage),
            ),
          ),
      ],
    );
  }

  static Person? _personFromJoinedRow(PersonRow? person, FaceRow? avatarFace, ImageRow? avatarImage) {
    if (person == null) return null;
    return personFromRow(person, avatar: avatarFromFaceRow(avatarFace, avatarImage));
  }

  Future<Map<int, int>> faceCountsForImages(Iterable<int> imageIds) async {
    if (imageIds.isEmpty) return const {};

    final count = faces.id.count();
    final query = selectOnly(faces)
      ..addColumns([faces.imageId, count])
      ..where(faces.imageId.isIn(imageIds))
      ..groupBy([faces.imageId]);
    return {for (final row in await query.get()) row.read(faces.imageId)!: row.read(count) ?? 0};
  }
}
