import '../models/models.dart';

/// Sent once the worker has opened and initialized the database.
class StorageReady {
  const StorageReady({required this.settings});

  final StorageSettings settings;
}

/// Sent when the worker cannot open the database.
class StorageWorkerStartupError {
  const StorageWorkerStartupError(this.error);

  final RemoteError error;
}

/// Sent when the worker fails after startup.
class StorageWorkerFailure {
  const StorageWorkerFailure(this.error);

  final RemoteError error;
}

/// Sent when the worker has closed the database and is exiting.
class StorageStopped {
  const StorageStopped();
}

/// Base type for one storage request response.
sealed class StorageResponse {
  const StorageResponse(this.id);

  final int id;
}

final class StorageFailure extends StorageResponse {
  const StorageFailure(super.id, this.error);

  final RemoteError error;
}

final class UpdateSettingsResponse extends StorageResponse {
  const UpdateSettingsResponse(super.id, this.change, this.settings);

  final SettingsChange change;
  final StorageSettings settings;
}

final class StorageVoidResponse extends StorageResponse {
  const StorageVoidResponse(super.id, {this.settings});

  final StorageSettings? settings;
}

final class StorageStatsResponse extends StorageResponse {
  const StorageStatsResponse(super.id, this.stats);

  final StorageStats stats;
}

final class ImageByRelativePathResponse extends StorageResponse {
  const ImageByRelativePathResponse(super.id, this.image);

  final StoredImage? image;
}

final class PlanScanResponse extends StorageResponse {
  const PlanScanResponse(super.id, this.plan);

  final ScanPlan plan;
}

final class SaveImageResultResponse extends StorageResponse {
  const SaveImageResultResponse(super.id, this.image);

  final StoredImage image;
}

final class PersonResponse extends StorageResponse {
  const PersonResponse(super.id, this.person);

  final Person? person;
}

final class ImageNeighboursForPersonResponse extends StorageResponse {
  const ImageNeighboursForPersonResponse(super.id, this.images);

  final List<StoredImage> images;
}

/// Messages emitted by active watch requests.
sealed class StorageWatchMessage {
  const StorageWatchMessage(this.watchId);

  final int watchId;
}

final class StorageWatchEvent extends StorageWatchMessage {
  const StorageWatchEvent(super.watchId, this.faces);

  final List<StoredFace> faces;
}

/// One emission of a whole-library image watch.
final class StorageImagesWatchEvent extends StorageWatchMessage {
  const StorageImagesWatchEvent(super.watchId, this.images);

  final List<StoredImage> images;
}

/// One emission of the people watch.
final class StoragePersonsWatchEvent extends StorageWatchMessage {
  const StoragePersonsWatchEvent(super.watchId, this.people);

  final List<Person> people;
}

/// One emission of a single-person watch.
final class StoragePersonWatchEvent extends StorageWatchMessage {
  const StoragePersonWatchEvent(super.watchId, this.person);

  final Person? person;
}

/// One emission of a person's image watch.
final class StoragePersonImagesWatchEvent extends StorageWatchMessage {
  const StoragePersonImagesWatchEvent(super.watchId, this.images);

  final List<StoredImage> images;
}

final class StorageWatchError extends StorageWatchMessage {
  const StorageWatchError(super.watchId, this.error);

  final RemoteError error;
}

final class StorageWatchDone extends StorageWatchMessage {
  const StorageWatchDone(super.watchId);
}

enum RemoteErrorKind { storage, schemaTooNew, notPhloreto, unexpected }

/// Serializable representation of an error thrown inside the worker.
class RemoteError {
  const RemoteError({required this.kind, required this.message, this.type, this.stackTrace});

  final RemoteErrorKind kind;
  final String message;
  final String? type;
  final String? stackTrace;
}
