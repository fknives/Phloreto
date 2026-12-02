import 'package:drift/drift.dart';

import '../models/models.dart';
import '../row_to_model/rows.dart';
import '../storage_db.dart';
import 'settings_actions.dart';

mixin ImageActions on StorageDatabaseBase, SettingsActions {
  JoinedSelectStatement<HasResultSet, dynamic> get _getImageWithFaceCount =>
      select(images).join([leftOuterJoin(faces, faces.imageId.equalsExp(images.id))])
        ..addColumns([faces.id.count()])
        ..groupBy([images.id])
        ..orderBy([OrderingTerm.asc(images.relativePath)]);

  Future<StoredImage?> imageByRelativePath(String relativePath) async {
    final query = _getImageWithFaceCount..where(images.relativePath.equals(relativePath));
    final row = await query.getSingleOrNull();
    if (row == null) return null;

    return storedImageFromRow(row.readTable(images), faceCount: row.read(faces.id.count()) ?? 0);
  }

  Future<StoredImage?> imageById(int imageId) async {
    final query = _getImageWithFaceCount..where(images.id.equals(imageId));
    final row = await query.getSingleOrNull();
    if (row == null) return null;

    return storedImageFromRow(row.readTable(images), faceCount: row.read(faces.id.count()) ?? 0);
  }

  Future<ScanPlan> planScan(Iterable<ImageStamp> files) async {
    final ts = clock.nowMillis();
    final manifestByPath = <String, ImageStamp>{for (final file in files) file.relativePath: file};

    final pathsToScan = <String>[];
    final manifestImages = <StoredImage>[];
    final missingImageIds = <int>[];

    await transaction(() async {
      final allStoredImages = await _listImages();
      final storedByPath = <String, StoredImage>{for (final stored in allStoredImages) stored.relativePath: stored};

      for (final stamp in manifestByPath.values) {
        final stored = storedByPath[stamp.relativePath];
        final needsScan =
            stored == null ||
            stored.sizeBytes != stamp.sizeBytes ||
            stored.mtimeMs != stamp.mtimeMs ||
            stored.processedAt == null ||
            stored.error != null ||
            stored.missingAt != null;

        if (stored == null || needsScan) {
          pathsToScan.add(stamp.relativePath);
        }

        if (stored != null) {
          await (update(images)..where((t) => t.id.equals(stored.id))).write(
            ImagesCompanion(lastSeenAt: Value(ts), missingAt: const Value<int?>(null)),
          );
          manifestImages.add(stored.markSeen(ts));
        }
      }

      for (final stored in allStoredImages) {
        if (manifestByPath.containsKey(stored.relativePath) || stored.missingAt != null) {
          continue;
        }
        missingImageIds.add(stored.id);
        await (update(images)..where((t) => t.id.equals(stored.id))).write(ImagesCompanion(missingAt: Value(ts)));
      }
    });

    return ScanPlan(pathsToScan: pathsToScan, images: manifestImages, missingImageIds: missingImageIds);
  }

  /// Watches every stored image row, including face counts, ordered by path.
  ///
  /// The query joins faces so a change to a face (create, delete, reassign) re-emits the affected image.
  Stream<List<StoredImage>> watchImages() {
    return _getImageWithFaceCount.watch().map(_storedImagesFromRows);
  }

  Future<List<StoredImage>> _listImages() async {
    return _storedImagesFromRows(await _getImageWithFaceCount.get());
  }

  List<StoredImage> _storedImagesFromRows(List<TypedResult> rows) {
    return [
      for (final row in rows) storedImageFromRow(row.readTable(images), faceCount: row.read(faces.id.count()) ?? 0),
    ];
  }
}
