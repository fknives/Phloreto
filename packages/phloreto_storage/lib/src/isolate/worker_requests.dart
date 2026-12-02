import '../models/models.dart';

/// First command sent to the storage worker after it publishes its port.
class StorageInitCommand {
  const StorageInitCommand({
    required this.folderPath,
    required this.pipeline,
    required this.recognition,
    required this.clusterAlgorithm,
  });

  final String folderPath;
  final PipelineIdentity pipeline;
  final RecognitionSettings recognition;
  final String clusterAlgorithm;
}

/// Calls made by the storage client.
sealed class StorageRequest {
  const StorageRequest(this.id);

  final int id;
}

final class UpdateSettingsRequest extends StorageRequest {
  const UpdateSettingsRequest(super.id, {this.pipeline, this.recognition, this.clusterAlgorithm});

  final PipelineIdentity? pipeline;
  final RecognitionSettings? recognition;
  final String? clusterAlgorithm;
}

final class MarkScanCompleteRequest extends StorageRequest {
  const MarkScanCompleteRequest(super.id);
}

final class ReclusterRequest extends StorageRequest {
  const ReclusterRequest(super.id);
}

final class ResetFaceDataRequest extends StorageRequest {
  const ResetFaceDataRequest(super.id);
}

final class StorageStatsRequest extends StorageRequest {
  const StorageStatsRequest(super.id);
}

final class InvalidateVectorIndexRequest extends StorageRequest {
  const InvalidateVectorIndexRequest(super.id);
}

final class DeleteDatabaseRequest extends StorageRequest {
  const DeleteDatabaseRequest(super.id, this.folderPath);

  final String folderPath;
}

final class ImageByRelativePathRequest extends StorageRequest {
  const ImageByRelativePathRequest(super.id, this.relativePath);

  final String relativePath;
}

final class PlanScanRequest extends StorageRequest {
  const PlanScanRequest(super.id, this.files);

  final List<ImageStamp> files;
}

final class SaveImageResultRequest extends StorageRequest {
  const SaveImageResultRequest(
    super.id, {
    required this.relativePath,
    required this.width,
    required this.height,
    required this.sizeBytes,
    required this.mtimeMs,
    required this.detectedFaces,
    this.error,
  });

  final String relativePath;
  final int width;
  final int height;
  final int sizeBytes;
  final int mtimeMs;
  final List<NewFace> detectedFaces;
  final String? error;
}

final class PersonByIdRequest extends StorageRequest {
  const PersonByIdRequest(super.id, this.personId);

  final int personId;
}

final class ImageNeighboursForPersonRequest extends StorageRequest {
  const ImageNeighboursForPersonRequest(super.id, this.personId, this.relativePath, this.order);

  final int personId;
  final String relativePath;
  final ImageSortOrder order;
}

final class RenamePersonRequest extends StorageRequest {
  const RenamePersonRequest(super.id, this.personId, this.name);

  final int personId;
  final String? name;
}

final class SetPersonPinnedRequest extends StorageRequest {
  const SetPersonPinnedRequest(super.id, this.personId, this.pinned);

  final int personId;
  final bool pinned;
}

final class SetPersonAvatarRequest extends StorageRequest {
  const SetPersonAvatarRequest(super.id, this.personId, this.faceId);

  final int personId;
  final int? faceId;
}

final class MergePersonsRequest extends StorageRequest {
  const MergePersonsRequest(super.id, this.sourcePersonIds, this.targetPersonId);

  final List<int> sourcePersonIds;
  final int targetPersonId;
}

final class AssignFaceToPersonRequest extends StorageRequest {
  const AssignFaceToPersonRequest(super.id, this.faceId, this.personId);

  final int faceId;
  final int personId;
}

final class CreatePersonForFaceRequest extends StorageRequest {
  const CreatePersonForFaceRequest(super.id, this.faceId, this.name);

  final int faceId;
  final String name;
}

final class WatchStartRequest extends StorageRequest {
  const WatchStartRequest(super.id, this.relativePath);

  final String relativePath;
}

/// Starts watching every stored image row.
final class WatchImagesStartRequest extends StorageRequest {
  const WatchImagesStartRequest(super.id);
}

/// Starts watching people with their image and face counts.
final class WatchPersonsStartRequest extends StorageRequest {
  const WatchPersonsStartRequest(super.id);
}

/// Starts watching one person.
final class WatchPersonStartRequest extends StorageRequest {
  const WatchPersonStartRequest(super.id, this.personId);

  final int personId;
}

/// Starts watching the images where one person appears.
final class WatchPersonImagesStartRequest extends StorageRequest {
  const WatchPersonImagesStartRequest(super.id, this.personId, this.order);

  final int personId;
  final ImageSortOrder order;
}

final class WatchCancelRequest extends StorageRequest {
  const WatchCancelRequest(super.id);
}

final class CloseRequest extends StorageRequest {
  const CloseRequest(super.id);
}
