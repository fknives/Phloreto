import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_storage/phloreto_storage.dart';

import 'sources/image_folder/image_dimensions/image_dimensions.dart';
import 'sources/image_folder/image_folder.dart';

/// The stored outcome of [stored], shared by both image mappers.
ImageOutcome storedImageOutcome(StoredImage? stored) {
  if (stored == null) return const ImageNotProcessed();
  if (stored.error != null) return ImageFailed(stored.error!);
  return stored.isProcessed ? const ImageProcessed() : const ImageNotProcessed();
}

extension RecognitionConfigMapping on RecognitionConfig {
  RecognitionSettings toStorage() {
    return RecognitionSettings(
      minScore: minScore,
      nmsThreshold: nmsThreshold,
      maxDistance: maxDistance,
      minFaces: minFaces,
    );
  }
}

extension RecognitionSettingsMapping on RecognitionSettings {
  RecognitionConfig toDomain() {
    return RecognitionConfig(
      minScore: minScore,
      nmsThreshold: nmsThreshold,
      maxDistance: maxDistance,
      minFaces: minFaces,
    );
  }
}

extension ImageFileMapping on ImageFile {
  /// Maps the manifest row, preferring stored dimensions once the scanner has seen the current file.
  /// [dimensions] is the metadata fallback for new or changed files and for rows that failed before decoding.
  LibraryImage toDomain({StoredImage? stored, ImageDimensions? dimensions}) {
    final fileDimensions = dimensions != null && dimensions.isValid ? dimensions : null;
    final storedWidth = stored?.width ?? 0;
    final storedHeight = stored?.height ?? 0;
    final storedMatchesFile = stored != null && stored.sizeBytes == sizeBytes && stored.mtimeMs == mtimeMs;
    final useFileDimensions = fileDimensions != null && (!storedMatchesFile || storedWidth <= 0 || storedHeight <= 0);
    final width = useFileDimensions
        ? fileDimensions.width
        : (storedWidth > 0 ? storedWidth : fileDimensions?.width ?? 0);
    final height = useFileDimensions
        ? fileDimensions.height
        : (storedHeight > 0 ? storedHeight : fileDimensions?.height ?? 0);

    return LibraryImage(
      relativePath: relativePath,
      name: name,
      subdirectory: subdirectory,
      sizeBytes: sizeBytes,
      mtimeMs: mtimeMs,
      width: width,
      height: height,
      faceCount: stored?.faceCount ?? 0,
      outcome: storedImageOutcome(stored),
    );
  }

  ImageStamp toStamp() {
    return ImageStamp(relativePath: relativePath, sizeBytes: sizeBytes, mtimeMs: mtimeMs);
  }
}

extension StoredImageMapping on StoredImage {
  LibraryImage toDomain() {
    final separator = relativePath.lastIndexOf('/');
    return LibraryImage(
      relativePath: relativePath,
      name: separator < 0 ? relativePath : relativePath.substring(separator + 1),
      subdirectory: separator < 0 ? '' : relativePath.substring(0, separator),
      sizeBytes: sizeBytes,
      mtimeMs: mtimeMs,
      width: width,
      height: height,
      faceCount: faceCount,
      outcome: storedImageOutcome(this),
    );
  }
}

extension AvatarMapping on Avatar {
  PersonAvatar toDomain() {
    return PersonAvatar(
      faceId: faceId,
      relativePath: imageRelativePath,
      box: ImageBox(x1: box.x1, y1: box.y1, x2: box.x2, y2: box.y2),
      imageWidth: imageWidth,
      imageHeight: imageHeight,
    );
  }
}

extension PersonMapping on Person {
  PersonSummary toDomain() {
    return PersonSummary(id: id, name: name, isPinned: isPinned, avatar: avatar?.toDomain());
  }
}

extension StoredFaceMapping on StoredFace {
  FaceDetails toDomain(String imageRelativePath) {
    return FaceDetails(
      id: id,
      imageRelativePath: imageRelativePath,
      box: ImageBox(x1: box.x1, y1: box.y1, x2: box.x2, y2: box.y2),
      score: score,
      person: person?.toDomain(),
    );
  }
}
