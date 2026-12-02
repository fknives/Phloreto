import '../models/models.dart';
import '../storage_db.dart';

StoredFace storedFaceFromRow(FaceRow row, {Person? person}) {
  return StoredFace(
    id: row.id,
    imageId: row.imageId,
    box: BoxOnImage(x1: row.x1, y1: row.y1, x2: row.x2, y2: row.y2),
    score: row.score,
    person: person,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );
}

Avatar? avatarFromFaceRow(FaceRow? face, ImageRow? image) {
  if (face == null || image == null) return null;
  return Avatar(
    faceId: face.id,
    imageRelativePath: image.relativePath,
    box: BoxOnImage(x1: face.x1, y1: face.y1, x2: face.x2, y2: face.y2),
    imageWidth: image.width,
    imageHeight: image.height,
  );
}
