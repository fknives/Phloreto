import 'dart:async';

import 'package:phloreto/data/mappers.dart';
import 'package:phloreto/data/recognition_pipeline.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_storage/phloreto_storage.dart';

/// A small [Storage] double for unit tests.
///
/// Only the members the library repository and scan service use are implemented.
/// Everything else goes through [noSuchMethod] and fails loudly if a test starts depending on it.
class FakeStorage implements Storage {
  FakeStorage({List<StoredImage> images = const []})
    : plan = ScanPlan(pathsToScan: const [], images: images, missingImageIds: const []);

  ScanPlan plan;
  List<StoredFace> faces = const [];
  List<Person> persons = const [];
  Person? person;
  List<StoredImage> personImages = const [];
  Object? watchFacesError;
  Object? watchPersonsError;
  Object? watchPersonError;
  Object? personByIdError;
  Object? imageNeighboursError;
  Object? watchImagesForPersonError;
  Object? renamePersonError;
  Object? setPinnedError;
  Object? setAvatarError;
  Object? assignFaceError;
  Object? createPersonError;
  Object? mergeError;
  Object? closeError;
  Object? saveImageError;
  int planCalls = 0;
  int saveCalls = 0;
  int closeCalls = 0;
  bool markedComplete = false;
  final List<String> savedPaths = [];
  final List<int> savedFaceCounts = [];
  final StreamController<List<StoredImage>> _watch = StreamController<List<StoredImage>>.broadcast();

  @override
  Stream<List<StoredFace>> watchFacesForImage(String relativePath) {
    final error = watchFacesError;
    if (error != null) return Stream.error(error, StackTrace.current);
    return Stream.value(faces);
  }

  @override
  StorageSettings get settings => StorageSettings(
    pipeline: recognitionPipeline,
    clusterAlgorithm: 'test',
    recognition: RecognitionConfig.defaults.toStorage(),
    createdAt: 0,
    updatedAt: 0,
  );

  @override
  Future<ScanPlan> planScan(Iterable<ImageStamp> files) async {
    planCalls++;
    return plan;
  }

  @override
  Stream<List<StoredImage>> watchImages() => _watch.stream;

  @override
  Future<StoredImage> saveImageResult({
    required String relativePath,
    required int width,
    required int height,
    required int sizeBytes,
    required int mtimeMs,
    required List<NewFace> detectedFaces,
    String? error,
  }) async {
    saveCalls++;
    savedPaths.add(relativePath);
    savedFaceCounts.add(detectedFaces.length);
    final failure = saveImageError;
    if (failure != null) throw failure;
    return StoredImage(
      id: saveCalls,
      relativePath: relativePath,
      width: width,
      height: height,
      sizeBytes: sizeBytes,
      mtimeMs: mtimeMs,
      lastSeenAt: 1,
      faceCount: detectedFaces.length,
      processedAt: error == null ? 1 : null,
      error: error,
    );
  }

  @override
  Future<void> markScanComplete() async {
    markedComplete = true;
  }

  final mergeCalls = <({List<int> sources, int target})>[];

  @override
  Future<void> mergePersons({required Iterable<int> sourcePersonIds, required int targetPersonId}) async {
    mergeCalls.add((sources: sourcePersonIds.toList(growable: false), target: targetPersonId));
    final error = mergeError;
    if (error != null) throw error;
  }

  final assignFaceCalls = <({int faceId, int personId})>[];

  @override
  Future<void> assignFaceToPerson(int faceId, int personId) async {
    assignFaceCalls.add((faceId: faceId, personId: personId));
    final error = assignFaceError;
    if (error != null) throw error;
  }

  final createPersonCalls = <({int faceId, String name})>[];

  @override
  Future<Person> createPersonForFace(int faceId, {required String name}) async {
    createPersonCalls.add((faceId: faceId, name: name));
    final error = createPersonError;
    if (error != null) throw error;
    return Person(id: createPersonCalls.length, name: name, isPinned: true, createdAt: 0, updatedAt: 0);
  }

  final renameCalls = <({int personId, String? name})>[];

  @override
  Future<void> renamePerson(int personId, String? name) async {
    renameCalls.add((personId: personId, name: name));
    final error = renamePersonError;
    if (error != null) throw error;
  }

  final pinnedCalls = <({int personId, bool pinned})>[];

  @override
  Future<void> setPersonPinned(int personId, bool pinned) async {
    pinnedCalls.add((personId: personId, pinned: pinned));
    final error = setPinnedError;
    if (error != null) throw error;
  }

  final avatarCalls = <({int personId, int? faceId})>[];

  @override
  Future<void> setPersonAvatar(int personId, int? faceId) async {
    avatarCalls.add((personId: personId, faceId: faceId));
    final error = setAvatarError;
    if (error != null) throw error;
  }

  ImageSortOrder? lastImagesOrder;
  ImageSortOrder? lastWatchImagesOrder;

  @override
  Stream<List<Person>> watchPersons() {
    final error = watchPersonsError;
    if (error != null) return Stream.error(error, StackTrace.current);
    return Stream.value(persons);
  }

  @override
  Stream<Person?> watchPerson(int personId) {
    final error = watchPersonError;
    if (error != null) return Stream.error(error, StackTrace.current);
    return Stream.value(person);
  }

  @override
  Future<Person?> personById(int personId) async {
    final error = personByIdError;
    if (error != null) throw error;
    return person;
  }

  @override
  Future<List<StoredImage>> imageNeighboursForPerson(
    int personId,
    String relativePath, {
    ImageSortOrder order = ImageSortOrder.name,
  }) async {
    lastImagesOrder = order;
    final error = imageNeighboursError;
    if (error != null) throw error;

    final images = personImages;
    final index = images.indexWhere((image) => image.relativePath == relativePath);
    if (index < 0) return const [];
    final start = index > 0 ? index - 1 : 0;
    final end = index + 2 < images.length ? index + 2 : images.length;
    return images.sublist(start, end);
  }

  @override
  Stream<List<StoredImage>> watchImagesForPerson(int personId, {ImageSortOrder order = ImageSortOrder.name}) {
    lastWatchImagesOrder = order;
    final error = watchImagesForPersonError;
    if (error != null) return Stream.error(error, StackTrace.current);
    return Stream.value(personImages);
  }

  @override
  Future<void> close() async {
    closeCalls++;
    final error = closeError;
    if (error != null) throw error;
  }

  void emitRows(List<StoredImage> rows) {
    if (!_watch.isClosed) _watch.add(rows);
  }

  void emitWatchError(Object error) {
    if (!_watch.isClosed) _watch.addError(error);
  }

  Future<void> closeWatch() => _watch.close();

  Future<void> dispose() async {
    if (!_watch.isClosed) await _watch.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A [LibrarySession] opener that hands out [storage] and counts calls.
class FakeStorageOpener {
  FakeStorageOpener(this.storage, {this.error});

  final Storage storage;
  Object? error;
  int calls = 0;
  RecognitionConfig? lastRecognition;

  Future<Storage> call({required String folderPath, required RecognitionConfig recognition}) async {
    calls++;
    lastRecognition = recognition;
    final failure = error;
    if (failure != null) throw failure;
    return storage;
  }
}
