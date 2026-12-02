import 'dart:async';

import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_storage/phloreto_storage.dart' as storage;

import '../mappers.dart';
import '../sources/sources.dart';

/// [PeopleRepository] backed by the shared storage connection.
class PeopleRepositoryImpl implements PeopleRepository {
  PeopleRepositoryImpl(this._session);

  final LibrarySession _session;

  @override
  Stream<AppResult<List<PersonSummary>>> watch() {
    return _session.watchWithStorage(
      PeopleFailure(AppFailureReason.noLibraryOpen),
      (error, stackTrace) => PeopleFailure(AppFailureReason.readPeople, cause: error, stackTrace: stackTrace),
      (database) => database.watchPersons().map(_toDomain),
    );
  }

  @override
  Stream<AppResult<PersonSummary?>> watchPerson(int personId) {
    return _session.watchWithStorage(
      PeopleFailure(AppFailureReason.noLibraryOpen),
      (error, stackTrace) => PeopleFailure(AppFailureReason.readPerson, cause: error, stackTrace: stackTrace),
      (database) => database.watchPerson(personId).map((person) => person?.toDomain()),
    );
  }

  @override
  Future<AppResult<List<LibraryImage>>> imageNeighboursFor(
    int personId,
    String relativePath, {
    ImageOrder order = ImageOrder.name,
  }) {
    return _withStorage(AppFailureReason.readPersonImages, (database) async {
      final images = await database.imageNeighboursForPerson(personId, relativePath, order: _orderToStorage(order));
      return [for (final image in images) image.toDomain()];
    });
  }

  @override
  Stream<AppResult<List<LibraryImage>>> watchImagesForPerson(int personId, {ImageOrder order = ImageOrder.name}) {
    return _session.watchWithStorage(
      PeopleFailure(AppFailureReason.noLibraryOpen),
      (error, stackTrace) => PeopleFailure(AppFailureReason.readPersonImages, cause: error, stackTrace: stackTrace),
      (database) => database
          .watchImagesForPerson(personId, order: _orderToStorage(order))
          .map((images) => [for (final image in images) image.toDomain()]),
    );
  }

  static storage.ImageSortOrder _orderToStorage(ImageOrder order) => switch (order) {
    ImageOrder.name => storage.ImageSortOrder.name,
    ImageOrder.newest => storage.ImageSortOrder.newest,
    ImageOrder.oldest => storage.ImageSortOrder.oldest,
  };

  @override
  Future<AppResult<void>> rename(int personId, String? name) {
    return _withStorage(AppFailureReason.renamePerson, (database) => database.renamePerson(personId, name));
  }

  @override
  Future<AppResult<void>> setPinned(int personId, bool pinned) {
    return _withStorage(AppFailureReason.setPinned, (database) => database.setPersonPinned(personId, pinned));
  }

  @override
  Future<AppResult<void>> setAvatar(int personId, int? faceId) {
    return _withStorage(AppFailureReason.setAvatar, (database) => database.setPersonAvatar(personId, faceId));
  }

  @override
  Future<AppResult<void>> assignFace({required int faceId, required int personId}) {
    return _withStorage(AppFailureReason.assignFace, (database) => database.assignFaceToPerson(faceId, personId));
  }

  @override
  Future<AppResult<PersonSummary>> createPersonForFace({required int faceId, required String name}) {
    return _withStorage(
      AppFailureReason.createPersonForFace,
      (database) async => (await database.createPersonForFace(faceId, name: name)).toDomain(),
    );
  }

  @override
  Future<AppResult<void>> merge({required Iterable<int> sourcePersonIds, required int targetPersonId}) {
    return _withStorage(
      AppFailureReason.mergePeople,
      (database) => database.mergePersons(sourcePersonIds: sourcePersonIds, targetPersonId: targetPersonId),
    );
  }

  static List<PersonSummary> _toDomain(List<storage.Person> people) => [for (final person in people) person.toDomain()];

  Future<AppResult<T>> _withStorage<T>(AppFailureReason reason, Future<T> Function(storage.Storage database) action) {
    return _session.withStorage(
      PeopleFailure(AppFailureReason.noLibraryOpen),
      (error, stackTrace) => PeopleFailure(reason, cause: error, stackTrace: stackTrace),
      action,
    );
  }
}
