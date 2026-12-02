import 'dart:async';

import 'package:phloreto/domain/domain.dart';

/// Configurable [PeopleRepository] double shared by app tests.
class FakePeopleRepository implements PeopleRepository {
  FakePeopleRepository({
    List<PersonSummary>? people,
    this.person,
    List<LibraryImage>? personImages,
    this.peopleResult,
    AppResult<PersonSummary?>? personResult,
    AppResult<PersonSummary?>? targetResult,
    List<LibraryImage>? images,
    this.imagesResult,
    this.watchImagesResult,
    this.mergeResult = const Ok(null),
    this.renameResult = const Ok(null),
    this.setPinnedResult = const Ok(null),
    this.setAvatarResult = const Ok(null),
    this.assignResult = const Ok(null),
    this.createResult,
    this.never = false,
    this.loading = false,
    this.personBuilder,
  }) : people = people ?? const [],
       personImages = personImages ?? images ?? const [],
       personResult = personResult ?? targetResult;

  List<PersonSummary> people;
  PersonSummary? person;
  List<LibraryImage> personImages;

  List<LibraryImage> get images => personImages;
  set images(List<LibraryImage> value) => personImages = value;

  set initial(AppResult<List<PersonSummary>>? value) => peopleResult = value;

  AppResult<List<PersonSummary>>? peopleResult;
  AppResult<PersonSummary?>? personResult;
  AppResult<List<LibraryImage>>? imagesResult;
  AppResult<List<LibraryImage>>? watchImagesResult;
  AppResult<void> mergeResult;
  AppResult<void> renameResult;
  AppResult<void> setPinnedResult;
  AppResult<void> setAvatarResult;
  AppResult<void> assignResult;
  AppResult<PersonSummary>? createResult;

  bool never;
  bool loading;
  PersonSummary Function(int personId)? personBuilder;

  AppFailure? personFailure;
  AppFailure? imagesFailure;
  AppFailure? renameFailure;
  AppFailure? pinFailure;
  AppFailure? setAvatarFailure;

  int watchCalls = 0;
  int watchPersonCalls = 0;
  int watchImagesCalls = 0;
  int? watchedPersonId;
  ImageOrder? lastOrder;
  Future<void>? imagesGate;

  final List<({List<int> sources, int target})> mergeCalls = [];
  final List<(int personId, String? name)> renameCalls = [];
  final List<(int personId, bool pinned)> pinCalls = [];
  final List<(int personId, int? faceId)> setAvatarCalls = [];
  final List<({int faceId, int personId})> assignCalls = [];
  final List<({int faceId, String name})> createCalls = [];

  final StreamController<AppResult<List<PersonSummary>>> peopleUpdates =
      StreamController<AppResult<List<PersonSummary>>>.broadcast();
  final StreamController<AppResult<PersonSummary?>> personUpdates =
      StreamController<AppResult<PersonSummary?>>.broadcast();
  final StreamController<AppResult<List<LibraryImage>>> imageUpdates =
      StreamController<AppResult<List<LibraryImage>>>.broadcast();

  @override
  Stream<AppResult<List<PersonSummary>>> watch() async* {
    watchCalls++;
    if (never) return;
    yield peopleResult ?? Ok(people);
    yield* peopleUpdates.stream;
  }

  @override
  Stream<AppResult<PersonSummary?>> watchPerson(int personId) async* {
    watchPersonCalls++;
    watchedPersonId = personId;
    if (never) return;
    if (loading) {
      await Completer<void>().future;
      return;
    }
    final failure = personFailure;
    if (failure != null) {
      yield Err(failure);
      return;
    }
    yield personResult ?? Ok(personBuilder?.call(personId) ?? person);
    yield* personUpdates.stream;
  }

  @override
  Stream<AppResult<List<LibraryImage>>> watchImagesForPerson(
    int personId, {
    ImageOrder order = ImageOrder.name,
  }) async* {
    watchImagesCalls++;
    lastOrder = order;
    final gate = imagesGate;
    if (gate != null) await gate;
    if (never) return;
    if (loading) {
      await Completer<void>().future;
      return;
    }
    final failure = imagesFailure;
    if (failure != null) {
      yield Err(failure);
      return;
    }
    yield watchImagesResult ?? imagesResult ?? Ok(order.sort(personImages));
    yield* imageUpdates.stream;
  }

  @override
  Future<AppResult<List<LibraryImage>>> imageNeighboursFor(
    int personId,
    String relativePath, {
    ImageOrder order = ImageOrder.name,
  }) async {
    lastOrder = order;
    final failure = imagesFailure;
    if (failure != null) return Err(failure);
    final configured = imagesResult;
    if (configured != null) return configured;

    final images = order.sort(personImages);
    final index = images.indexWhere((image) => image.relativePath == relativePath);
    if (index < 0) return const Ok([]);
    final start = index > 0 ? index - 1 : 0;
    final end = index + 2 < images.length ? index + 2 : images.length;
    return Ok(images.sublist(start, end));
  }

  @override
  Future<AppResult<void>> rename(int personId, String? name) async {
    renameCalls.add((personId, name));
    final failure = renameFailure;
    if (failure != null) return Err(failure);
    if (renameResult.isErr) return renameResult;
    person = PersonSummary(
      id: personId,
      name: name,
      isPinned: name == null ? (person?.isPinned ?? false) : true,
      avatar: person?.avatar,
    );
    return renameResult;
  }

  @override
  Future<AppResult<void>> setPinned(int personId, bool pinned) async {
    pinCalls.add((personId, pinned));
    final failure = pinFailure;
    if (failure != null) return Err(failure);
    if (setPinnedResult.isErr) return setPinnedResult;
    person = person?.copyWith(isPinned: pinned);
    return setPinnedResult;
  }

  @override
  Future<AppResult<void>> setAvatar(int personId, int? faceId) async {
    setAvatarCalls.add((personId, faceId));
    final failure = setAvatarFailure;
    if (failure != null) return Err(failure);
    return setAvatarResult;
  }

  @override
  Future<AppResult<void>> assignFace({required int faceId, required int personId}) async {
    assignCalls.add((faceId: faceId, personId: personId));
    return assignResult;
  }

  @override
  Future<AppResult<void>> merge({required Iterable<int> sourcePersonIds, required int targetPersonId}) async {
    mergeCalls.add((sources: sourcePersonIds.toList(growable: false), target: targetPersonId));
    return mergeResult;
  }

  @override
  Future<AppResult<PersonSummary>> createPersonForFace({required int faceId, required String name}) async {
    createCalls.add((faceId: faceId, name: name));
    final result = createResult;
    if (result == null) throw UnimplementedError();
    return result;
  }

  void emit(AppResult<List<PersonSummary>> value) => peopleUpdates.add(value);

  Future<void> close() => dispose();

  Future<void> dispose() async {
    await peopleUpdates.close();
    await personUpdates.close();
    await imageUpdates.close();
  }
}
