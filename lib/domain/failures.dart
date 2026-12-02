/// Base class for expected, user-presentable failures.
///
/// Repository implementations translate third-party exceptions into these.
library;

/// Stable, localizable reason for a failure.
///
/// The UI maps this to localized copy; the domain never owns English text.
enum AppFailureReason {
  noLibraryOpen,
  readStats,
  updateSettings,
  invalidateIndex,
  deleteDatabase,
  resetFaceData,
  recluster,
  readPeople,
  readPerson,
  readPersonImages,
  renamePerson,
  setPinned,
  setAvatar,
  assignFace,
  mergePeople,
  createPersonForFace,
  readImage,
  readFaces,
  folderPickerFailed,
  couldNotOpenLibraryDatabase,
  couldNotPrepareLibrary,
  couldNotCloseLibrary,
  couldNotReadFolder,
  folderDoesNotExist,
  couldNotStopSyncBeforeDelete,
  couldNotStopSyncBeforeClose,
  scanServiceClosed,
  scanAlreadyRunning,
  couldNotStartScan,
  scanStoppedUnexpectedly,
  personNoLongerExists,
  imageNoLongerInLibrary,
  faceNoLongerExists,
}

sealed class AppFailure {
  const AppFailure(this.reason, {this.cause, this.stackTrace});

  /// What failed. Technical detail belongs in [cause].
  final AppFailureReason reason;
  final Object? cause;
  final StackTrace? stackTrace;

  @override
  String toString() => '$runtimeType($reason)';
}

final class FolderFailure extends AppFailure {
  const FolderFailure(super.reason, {super.cause, super.stackTrace});
}

final class StorageFailure extends AppFailure {
  const StorageFailure(super.reason, {super.cause, super.stackTrace});
}

final class SettingsFailure extends AppFailure {
  const SettingsFailure(super.reason, {super.cause, super.stackTrace});
}

final class PeopleFailure extends AppFailure {
  const PeopleFailure(super.reason, {super.cause, super.stackTrace});
}

final class ImageFailure extends AppFailure {
  const ImageFailure(super.reason, {super.cause, super.stackTrace});
}

final class ScanFailure extends AppFailure {
  const ScanFailure(super.reason, {super.cause, super.stackTrace});
}

final class NotFoundFailure extends AppFailure {
  const NotFoundFailure(super.reason, {super.cause, super.stackTrace});
}

final class PlatformFailure extends AppFailure {
  const PlatformFailure(super.reason, {super.cause, super.stackTrace});
}

final class ValidationFailure extends AppFailure {
  const ValidationFailure(super.reason, {super.cause, super.stackTrace});
}
