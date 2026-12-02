import 'constants.dart';
import 'isolate/storage_client.dart';
import 'models/models.dart';

/// Data operations available inside the storage database.
///
/// These are implemented by the worker-side database as well as the public [Storage] facade.
abstract interface class StorageData {
  /// The current settings row, loaded during [Storage.open].
  StorageSettings get settings;

  /// Persists new settings.
  ///
  /// This does not delete data. If [SettingsChange.pipelineChanged] is true, ask the user first, then call [resetFaceData].
  /// If [SettingsChange.clusterChanged] is true, call [recluster] to rebuild the automatic people from the stored embeddings.
  Future<SettingsChange> updateSettings({
    PipelineIdentity? pipeline,
    RecognitionSettings? recognition,
    String? clusterAlgorithm,
  });

  /// Hook for a completed scan; implementations may persist derived state.
  Future<void> markScanComplete();

  /// Rebuilds automatic people from the stored embeddings.
  ///
  /// Pinned people keep their members, names and avatars.
  /// Unpinned people are deleted, their faces become unassigned,
  /// and every unassigned face is grouped again using the current [StorageSettings.recognition] distance and `minFaces` values.
  Future<void> recluster();

  /// Destructive pipeline-change reset.
  ///
  /// Deletes all faces and people while keeping image dimensions and paths.
  /// Names, avatars, pins and merges are intentionally lost.
  Future<void> resetFaceData();

  /// Counts faces/people and reports the database and vector-index sizes.
  Future<StorageStats> stats();

  /// Deletes the persisted vector index. The next search/save rebuilds it.
  Future<void> invalidateVectorIndex();

  /// Returns one stored image by its relative path.
  Future<StoredImage?> imageByRelativePath(String relativePath);

  /// Watches every stored image row, including face counts, ordered by path.
  ///
  /// Emits again when an image row or one of its faces is added, changed or removed,
  /// for example after a scan saves a result or a face is reassigned.
  Stream<List<StoredImage>> watchImages();

  /// Compares a folder manifest with stored images.
  ///
  /// Updates `last_seen_at` for seen images and sets `missing_at` for rows whose files are no longer in the manifest.
  /// Returns the paths that need detection, every stored row whose file is in the manifest, and the ids of missing rows.
  Future<ScanPlan> planScan(Iterable<ImageStamp> files);

  /// Stores one successfully processed image.
  ///
  /// Each detection is matched to the image's existing faces by embedding similarity, using the stored recognition distance.
  /// Matching rows are updated in place, so their people and avatars survive the rescan.
  /// Unmatched old rows are deleted, and unmatched detections are inserted and grouped.
  /// Everything happens in one transaction.
  ///
  /// If [error] is set, the old faces are kept and only the error is recorded.
  Future<StoredImage> saveImageResult({
    required String relativePath,
    required int width,
    required int height,
    required int sizeBytes,
    required int mtimeMs,
    required List<NewFace> detectedFaces,
    String? error,
  });

  /// Watches the faces of one image, including their person associations.
  ///
  /// The stream emits again when faces, the image row, or a referenced person changes.
  Stream<List<StoredFace>> watchFacesForImage(String relativePath);

  /// Watches people, named people first.
  ///
  /// Each [Person] includes their resolved [Avatar] when available.
  Stream<List<Person>> watchPersons();

  /// Watches one person, or null when the person is removed.
  ///
  /// The person includes their resolved [Avatar] when available.
  Stream<Person?> watchPerson(int personId);

  /// Returns one person, or null when it is not present.
  ///
  /// The person includes their resolved [Avatar] when available.
  Future<Person?> personById(int personId);

  /// Lists the target image plus its immediate neighbours for a person, in [order].
  Future<List<StoredImage>> imageNeighboursForPerson(
    int personId,
    String relativePath, {
    ImageSortOrder order = ImageSortOrder.name,
  });

  /// Watches the images where a person appears, in [order].
  ///
  /// Emits again when the person's faces, the images or their face counts change.
  Stream<List<StoredImage>> watchImagesForPerson(int personId, {ImageSortOrder order = ImageSortOrder.name});

  /// Renames a person. Setting a name pins the person; clearing the name leaves the pin unchanged.
  Future<void> renamePerson(int personId, String? name);

  /// Pins or unpins a person so auto-clustering does not rewrite its members.
  Future<void> setPersonPinned(int personId, bool pinned);

  /// Selects the face used as the person's avatar.
  ///
  /// The face must belong to [personId].
  Future<void> setPersonAvatar(int personId, int? faceId);

  /// Hard merge: every source face moves to the target, then the sources are removed.
  ///
  /// The target is pinned. It keeps its own name and avatar.
  /// In [sourcePersonIds] order, the first source with a name or avatar fills a missing one.
  Future<void> mergePersons({required Iterable<int> sourcePersonIds, required int targetPersonId});

  /// Assigns an existing face to a person, moving it from its previous person.
  ///
  /// The target person is pinned so a later [recluster] keeps the assignment.
  /// The face keeps its id and embedding, so the vector index is unchanged.
  Future<void> assignFaceToPerson(int faceId, int personId);

  /// Creates a named, pinned person and assigns exactly [faceId] to it.
  ///
  /// This bypasses embedding similarity and `minFaces`,
  /// so it also works for a face that has no similar face to group with.
  /// The face becomes the avatar.
  Future<Person> createPersonForFace(int faceId, {required String name});

  /// Flushes WAL state and closes the underlying database.
  Future<void> close();
}

/// Lifecycle operations that need the storage worker, not just the database.
abstract interface class StorageAdmin {
  /// Closes the database, deletes the database and index files.
  /// Then reopens and initializes an empty database for the same folder.
  ///
  /// The caller must stop any detector scan before calling this.
  Future<void> deleteDatabase();
}

/// Public storage contract: data operations plus worker lifecycle operations.
///
/// The implementation runs in a dedicated worker isolate.
/// The app only sees this facade and does not need to know where the database lives.
abstract class Storage implements StorageData, StorageAdmin {
  /// Opens (and creates if needed) `<folder>/.phloreto/phloreto.db`, then returns the facade.
  static Future<Storage> open({
    required String folderPath,
    required PipelineIdentity pipeline,
    required RecognitionSettings recognition,
    String clusterAlgorithm = defaultClusterAlgorithm,
  }) {
    return StorageClient.open(
      folderPath: folderPath,
      pipeline: pipeline,
      recognition: recognition,
      clusterAlgorithm: clusterAlgorithm,
    );
  }
}
