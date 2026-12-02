import '../models/models.dart';
import '../storage_db.dart';

StoredImage storedImageFromRow(ImageRow row, {required int faceCount}) {
  return StoredImage(
    id: row.id,
    relativePath: row.relativePath,
    width: row.width,
    height: row.height,
    sizeBytes: row.sizeBytes,
    mtimeMs: row.mtimeMs,
    processedAt: row.processedAt,
    lastSeenAt: row.lastSeenAt,
    missingAt: row.missingAt,
    error: row.error,
    faceCount: faceCount,
  );
}
