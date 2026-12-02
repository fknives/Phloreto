import '../../domain/failures.dart';

/// Every piece of English, user-facing copy in the app.
///
/// Reach it from a widget with `context.l`.
class En {
  const En();

  // Brand and app chrome.
  final String appName = 'Phloreto';
  final String photosTab = 'Photos';
  final String peopleTab = 'People';
  final String syncTab = 'Sync';
  final String badgeOverflow = '99+';
  final String back = 'Back';
  final String loading = 'Loading';
  final String cancel = 'Cancel';
  final String deleteAction = 'Delete';
  final String unknown = 'Unknown';
  final String unnamed = 'Unnamed';
  final String emptyValue = '—';

  // Picker.
  final String welcomeTitle = 'Welcome to Phloreto';
  final String welcomeBody =
      'Pick a folder to get started. Browse your photos, filter by the people in them, '
      'and keep everything on this machine.';
  final String localOnlyFooter = 'Local only · no upload, no cloud';
  final String selectFolder = 'Select folder';
  final String selectFolderCta = 'Select folder…';
  final String waitingForFolder = 'Waiting for folder…';
  final String openingLibrary = 'Opening library…';
  final String scanningFolder = 'Scanning folder…';
  final String readingImageSizes = 'Reading image sizes…';
  final String chooseAnotherFolder = 'Choose another folder…';
  final String couldNotOpenFolderTitle = 'Could not open this folder';
  final String couldNotOpenFolderMessage = 'Could not open this folder.';
  final String folderPickerFailed = 'The folder picker could not be opened. Try again.';

  // Common actions and errors.
  final String tryAgain = 'Try again';
  final String screenNotFoundTitle = 'Screen not found';
  final String routeMissingMessage = 'This route does not exist.';
  final String goToPhotos = 'Go to Photos';
  final String noLibraryOpen = 'No library is open.';
  final String couldNotOpenLibraryDatabase = 'Could not open the library database.';
  final String couldNotPrepareLibrary = 'Could not prepare this library.';
  final String couldNotCloseLibrary = 'Could not close the library.';
  final String couldNotReadFolder = 'Could not read this folder.';
  final String folderDoesNotExist = 'The folder does not exist.';

  // Theme mode.
  final String themeSystem = 'Theme: system';
  final String themeLight = 'Theme: light';
  final String themeDark = 'Theme: dark';
  final String languageSystem = 'Language: system';
  final String languageEnglish = 'Language: English';
  final String languageHungarian = 'Language: Hungarian';

  // Placeholders retained for routes still under construction.
  final String screenPlaceholderMessage = 'This screen is wired into the router and will be built in the next round.';
  final String routePlaceholderMessage = 'This route is wired. The screen will be built in the next round.';

  // Merge people.
  final String mergePersonsTitle = 'Merge persons';
  final String merge = 'Merge';
  final String targetKeepsCaption = 'target · keeps the name, avatar and pin';
  final String mergeExplanation =
      'Selected people are merged into the target. The target keeps its name and avatar; a '
      'source only fills a missing name or avatar. All faces move, sources are deleted.';
  final String personNoLongerExists = 'This person no longer exists.';
  final String couldNotOpenPersonTitle = 'Could not open this person';

  // Person detail.
  final String personTitle = 'Person';
  final String mergeEllipsis = 'Merge…';
  final String imagesUnavailable = 'Images unavailable';
  final String loadingImages = 'Loading images…';
  final String noImages = 'No images';
  final String pinned = 'pinned';
  final String unpinPersonTooltip = 'Unpin person — allow regrouping to rebuild them automatically.';
  final String pinPersonTooltip = 'Pin person — keep their name, avatar and faces when people are regrouped.';
  final String updatingPin = 'Updating pin';
  final String nameLabel = 'Name';
  final String unnamedHint = 'Unnamed';
  final String savingName = 'Saving name';
  final String noImagesYetTitle = 'No images yet';
  final String noImagesYetBody = 'Images of this person appear here once a scan assigns faces to them.';
  final String couldNotPreview = 'Could not preview';

  // Shared search.
  final String searchPeopleHint = 'Search people';
  final String clearSearchTooltip = 'Clear search';
  final String noPeopleMatchSearch = 'No people match your search.';

  // Viewer.
  final String previousImageTooltip = 'Previous image';
  final String nextImageTooltip = 'Next image';
  final String zoomOutTooltip = 'Zoom out';
  final String zoomInTooltip = 'Zoom in';
  final String hideDetailsTooltip = 'Hide details';
  final String showDetailsTooltip = 'Show details';
  final String couldNotOpenImageTitle = 'Could not open this image';
  final String imageNoLongerInLibrary = 'This image is no longer in the library.';
  final String revealInFileManager = 'Reveal in file manager';
  final String loadingFaces = 'Loading faces';
  final String loadingFacesMessage = 'Loading faces…';
  final String noFacesInImage = 'No faces in this image.';
  final String modifiedLabel = 'Modified';
  final String sizeLabel = 'Size';
  final String resolutionLabel = 'Resolution';
  final String pathLabel = 'Path';
  final String facesTitle = 'Faces';
  final String unassigned = 'Unassigned';
  final String assignFaceToPersonTooltip = 'Assign this face to a person';
  final String faceActionsTooltip = 'Face actions';
  final String setAsAvatar = 'Set as avatar';
  final String reassignFace = 'Reassign face…';
  final String seePersonImages = 'See person images';
  final String couldNotLoadImage = 'Could not load this image';

  // People screen.
  final String noPeopleYetTitle = 'No people yet';
  final String noPeopleYetBody = 'Run a sync to detect faces and group them into people.';
  final String goToSync = 'Go to sync';
  final String peopleTitle = 'People';
  final String couldNotReadPeople = 'Could not read people.';
  final String couldNotReadPeopleTitle = 'Could not read people';

  // Photos screen.
  final String photosTitle = 'Photos';
  final String sync = 'Sync';
  final String scanError = 'scan error';
  final String scanErrors = 'scan errors';
  final String notProcessed = 'not processed';
  final String allProcessed = 'all processed';
  final String missing = 'missing';
  final String noPhotosTitle = 'No photos here';
  final String noPhotosBody = 'This folder has no supported image files.';
  final String newestSort = 'Newest';
  final String oldestSort = 'Oldest';
  final String nameSort = 'Name';

  // Sync screen.
  final String syncTitle = 'Sync';
  final String syncDescription = 'Process unprocessed images and retry failed ones.';
  final String stopping = 'Stopping…';
  final String stop = 'Stop';
  final String syncing = 'Syncing';
  final String startSync = 'Start sync';
  final String stopped = 'Stopped';
  final String libraryTitle = 'Library';
  final String libraryDescription = 'Files in this folder and the data stored for them.';
  final String statImages = 'images';
  final String statProcessed = 'processed';
  final String statFailed = 'failed';
  final String statMissing = 'missing';
  final String statFaces = 'faces';
  final String statPeople = 'people';
  final String retryOnNextSync = 'retry on next sync';
  final String noLongerInFolder = 'no longer in the folder';
  final String configurationTitle = 'Configuration';
  final String configurationDescription = 'Adjust the face detection and grouping parameters.';
  final String resetToRecommended = 'Reset to recommended';
  final String minScoreLabel = 'min score';
  final String minScoreDescription =
      'Filters detections by confidence. Higher values reduce false positives but can miss faces.';
  final String minScoreTooltip =
      'Used by the YuNet detector as its minimum confidence. Detections below this score are discarded '
      'before NMS and embedding.';
  final String nmsLabel = 'NMS';
  final String nmsDescription =
      'Controls cleanup of overlapping face detections. Lower values remove more duplicates but can also '
      'remove genuine nearby faces; higher values keep more overlaps and may leave duplicate detections.';
  final String nmsTooltip =
      'Non-maximum suppression overlap threshold used by the YuNet detector. When two face detections '
      'overlap, the lower-confidence one is treated as a duplicate if the overlap is above this threshold. '
      'A value of 0 would remove almost every overlapping pair, including real neighbouring faces. '
      'Changing it invalidates face data.';
  final String maxDistanceLabel = 'max distance';
  final String maxDistanceDescription =
      'How similar two faces must appear to be grouped into one person. Lower values require a stronger '
      'resemblance; higher values group more loosely.';
  final String maxDistanceTooltip =
      'Maximum cosine distance (1 − similarity) between face embeddings. It compares how alike two faces '
      'look, not their graphical distance in the image. Used by insert-time grouping and recluster.';
  final String minFacesLabel = 'min faces';
  final String minFacesDescription = 'Similar faces needed to create a person. Lower values create more people.';
  final String minFacesTooltip =
      'Core-point threshold for automatic person creation in the grouping pass. Pinned people and manual '
      'assignments are unaffected. The slider covers 1–15; typed values above 15 are allowed.';
  final String detectionSettingsWarning =
      'Detection settings changed — applying deletes every face and person and rescans the folder.';
  final String groupingSettingsWarning = 'Grouping settings changed — applying rebuilds people from stored faces.';
  final String discard = 'Discard';
  final String applyAndRebuild = 'Apply & rebuild';
  final String apply = 'Apply';
  final String storageTitle = 'Storage';
  final String storageDescription = 'Database, WAL and the rebuildable face index on disk.';
  final String databaseLabel = 'database';
  final String walLabel = 'WAL';
  final String vectorIndexLabel = 'vector index';
  final String databaseTooltip =
      'SQLite database file. Stores image paths and dimensions, detected faces, embeddings and people.';
  final String walTooltip =
      'Write-ahead log and shared-memory file. Holds recent writes until they are checkpointed into the database; temporary growth during a scan is normal.';
  final String vectorIndexTooltip =
      'Rebuildable HNSW index used to find similar face embeddings quickly. Safe to invalidate; it rebuilds from the database when needed.';
  final String invalidateIndex = 'Invalidate index';
  final String deleteDatabase = 'Delete database';
  final String deletingStopsSync = 'Deleting will stop the running sync first.';
  final String deleteDatabaseConfirmation =
      'Delete the database and index? The folder stays selected; everything returns to “not processed”.';
  final String settingsAppliedDetection = 'Detection settings applied. Rescanning the folder.';
  final String settingsAppliedCluster = 'Grouping settings applied. People rebuilt.';
  final String settingsUnchanged = 'Settings unchanged.';
  final String vectorIndexCleared = 'Vector index cleared. It will rebuild on the next match.';
  final String databaseDeleted = 'Database deleted. Everything is unprocessed.';
  final String couldNotReadLibraryTitle = 'Could not read the library';
  final String scanServiceClosed = 'The scan service is closed.';
  final String scanAlreadyRunning = 'A scan is already running.';
  final String couldNotStartScan = 'Could not start the scan.';
  final String scanStoppedUnexpectedly = 'The scan stopped unexpectedly.';
  final String couldNotStopSyncBeforeDelete = 'Could not stop the sync before deleting.';
  final String couldNotStopSyncBeforeClose = 'Could not stop the sync before closing the folder.';
  final String folderTitle = 'Folder';
  final String folderDescription = 'Close the current folder and return to the folder picker.';
  final String closeFolder = 'Close folder';

  // Faces.
  final String assignFaceToPersonTitle = 'Assign face to a person';
  final String assignFace = 'Assign face';
  final String reassignExplanation =
      'Assign this detected face to the selected person to overwrite the automatic detection.';
  final String createNewPerson = 'Create a new person…';
  final String newPersonAvatarPlaceholder = '+';
  final String reassignPinsExplanation =
      'Picking a person assigns this face and pins that person, so a later recluster keeps the move.';
  final String movingFace = 'Moving face';
  final String couldNotOpenFaceTitle = 'Could not open this face';
  final String faceNoLongerExists = 'This face no longer exists.';
  final String newPersonTitle = 'New person';
  final String createPerson = 'Create person';
  final String exactlyOneFaceAssigned = 'Exactly one face is assigned. Similarity and “min faces” are ignored.';
  final String unassignedFace = 'Unassigned face';
  final String facePlaceholder = '?';

  // Domain failure copy.
  final String couldNotReadStorageStats = 'Could not read storage stats.';
  final String couldNotUpdateSettings = 'Could not update settings.';
  final String couldNotInvalidateVectorIndex = 'Could not invalidate the vector index.';
  final String couldNotDeleteDatabase = 'Could not delete the database.';
  final String couldNotResetFaceData = 'Could not reset face data.';
  final String couldNotRebuildPeople = 'Could not rebuild people.';
  final String couldNotReadPerson = 'Could not read this person.';
  final String couldNotReadPersonImages = "Could not read this person's images.";
  final String couldNotReadPersonImagesTitle = "Could not read this person's images";
  final String couldNotRenamePerson = 'Could not rename this person.';
  final String couldNotUpdatePin = 'Could not update the pin.';
  final String couldNotSetAvatar = 'Could not set the avatar.';
  final String couldNotMoveFace = 'Could not move this face.';
  final String couldNotMergePeople = 'Could not merge these people.';
  final String couldNotCreatePerson = 'Could not create this person.';
  final String couldNotReadImage = 'Could not read this image.';
  final String couldNotReadFaces = 'Could not read the faces in this image.';

  // Units.
  final String bytesUnit = 'B';
  final String kilobytesUnit = 'KB';
  final String megabytesUnit = 'MB';
  final String gigabytesUnit = 'GB';
  final String hoursUnit = 'h';
  final String minutesUnit = 'm';
  final String secondsUnit = 's';

  // Interpolated and pluralized copy.
  String mergeCountInto(int count, String target) => 'Merge $count into $target';

  String imageCount(int count) => '${_count(count)} ${count == 1 ? 'image' : 'images'}';

  String personCount(int count) => '${_count(count)} ${count == 1 ? 'person' : 'people'}';

  String faceCount(int count) => '${_count(count)} ${count == 1 ? 'face' : 'faces'}';

  String fileCount(int count) => '${_count(count)} ${count == 1 ? 'file' : 'files'}';

  String notProcessedCount(int count) => '${_count(count)} $notProcessed';

  String waitingToScan(int count) => '${_count(count)} waiting to scan';

  String imageSizesRead(int completed, int total) => '${_count(completed)} / ${_count(total)} sizes read';

  String scanErrorCount(int count) => '${_count(count)} ${count == 1 ? scanError : scanErrors}';

  String missingCount(int count) => '${_count(count)} $missing';

  String namedCount(int count) => '${_count(count)} named';

  String sortBy(String label) => 'Sort: $label';

  String openImage(String name) => 'Open $name';

  String fromImage(String name) => 'from $name';

  String faceFromImage(String name) => 'Face from $name';

  String assignTo(String name) => 'Assign to $name';

  String faceAssignedTo(String name) => 'Face assigned to $name';

  String progress(String processed, String total, int percent) => '$processed / $total · $percent%';

  String remaining(String count) => '$count remaining';

  String currentFile(String current) => 'current file: $current';

  String complete(String summary) => 'Complete · $summary';

  String finishedAt(String time) => 'Finished at $time';

  String scanWarning(int failures) =>
      '$failures ${failures == 1 ? 'image' : 'images'} could not be processed; '
      'the next scan will retry them.';

  String failureMessage(AppFailureReason reason) => switch (reason) {
    AppFailureReason.noLibraryOpen => noLibraryOpen,
    AppFailureReason.readStats => couldNotReadStorageStats,
    AppFailureReason.updateSettings => couldNotUpdateSettings,
    AppFailureReason.invalidateIndex => couldNotInvalidateVectorIndex,
    AppFailureReason.deleteDatabase => couldNotDeleteDatabase,
    AppFailureReason.resetFaceData => couldNotResetFaceData,
    AppFailureReason.recluster => couldNotRebuildPeople,
    AppFailureReason.readPeople => couldNotReadPeople,
    AppFailureReason.readPerson => couldNotReadPerson,
    AppFailureReason.readPersonImages => couldNotReadPersonImages,
    AppFailureReason.renamePerson => couldNotRenamePerson,
    AppFailureReason.setPinned => couldNotUpdatePin,
    AppFailureReason.setAvatar => couldNotSetAvatar,
    AppFailureReason.assignFace => couldNotMoveFace,
    AppFailureReason.mergePeople => couldNotMergePeople,
    AppFailureReason.createPersonForFace => couldNotCreatePerson,
    AppFailureReason.readImage => couldNotReadImage,
    AppFailureReason.readFaces => couldNotReadFaces,
    AppFailureReason.folderPickerFailed => folderPickerFailed,
    AppFailureReason.couldNotOpenLibraryDatabase => couldNotOpenLibraryDatabase,
    AppFailureReason.couldNotPrepareLibrary => couldNotPrepareLibrary,
    AppFailureReason.couldNotCloseLibrary => couldNotCloseLibrary,
    AppFailureReason.couldNotReadFolder => couldNotReadFolder,
    AppFailureReason.folderDoesNotExist => folderDoesNotExist,
    AppFailureReason.couldNotStopSyncBeforeDelete => couldNotStopSyncBeforeDelete,
    AppFailureReason.couldNotStopSyncBeforeClose => couldNotStopSyncBeforeClose,
    AppFailureReason.scanServiceClosed => scanServiceClosed,
    AppFailureReason.scanAlreadyRunning => scanAlreadyRunning,
    AppFailureReason.couldNotStartScan => couldNotStartScan,
    AppFailureReason.scanStoppedUnexpectedly => scanStoppedUnexpectedly,
    AppFailureReason.personNoLongerExists => personNoLongerExists,
    AppFailureReason.imageNoLongerInLibrary => imageNoLongerInLibrary,
    AppFailureReason.faceNoLongerExists => faceNoLongerExists,
  };

  String _count(int value) {
    final text = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      if (i > 0 && (text.length - i) % 3 == 0) buffer.write(',');
      buffer.write(text[i]);
    }
    return buffer.toString();
  }
}
