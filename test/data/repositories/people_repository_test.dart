import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/data/repositories/people_repository_impl.dart';
import 'package:phloreto/data/sources/library_session.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/platform/noop_app_log.dart';
import 'package:phloreto_storage/phloreto_storage.dart';

import '../../support/fake_storage.dart';

void main() {
  late FakeStorage fakeStorage;
  late LibrarySession session;
  late PeopleRepository sut;

  setUp(() {
    fakeStorage = FakeStorage();
    session = LibrarySession(openStorage: FakeStorageOpener(fakeStorage).call, log: NoopAppLog());
    addTearDown(session.close);
    addTearDown(fakeStorage.dispose);

    sut = PeopleRepositoryImpl(session);
  });

  group("watch", () {
    test('Given stored people When they are watched Then every person is mapped', () async {
      await session.ensureOpen('test/fixtures');
      fakeStorage.persons = const [_alice, _bob];

      final result = await sut.watch().first;

      final people = result.valueOrNull!;
      expect(people, hasLength(2));
      expect(people[0], _aliceDomain);
      expect(people[1], _bobDomain);
    });

    test('Given no open library When people are watched Then a missing-library failure is returned', () async {
      final result = await sut.watch().first;

      expect(result.failureOrNull, isA<PeopleFailure>());
      expect((result.failureOrNull! as PeopleFailure).reason, AppFailureReason.noLibraryOpen);
    });

    test('Given a storage watch failure When people are watched Then the read failure is mapped', () async {
      final error = StateError('watch people failed');
      await session.ensureOpen('test/fixtures');
      fakeStorage.watchPersonsError = error;

      final result = await sut.watch().first;

      expect(result.failureOrNull, isA<PeopleFailure>());
      final failure = result.failureOrNull! as PeopleFailure;
      expect(failure.reason, AppFailureReason.readPeople);
      expect(failure.cause, same(error));
      expect(failure.stackTrace, isNotNull);
    });
  });

  group("watchPerson", () {
    test('Given a stored person When that person is watched Then the person is mapped', () async {
      await session.ensureOpen('test/fixtures');
      fakeStorage.person = _alice;

      final result = await sut.watchPerson(1).first;

      final person = result.valueOrNull!;
      expect(person, _aliceDomain);
    });

    test('Given no stored person When that person is watched Then null is emitted', () async {
      await session.ensureOpen('test/fixtures');

      final result = await sut.watchPerson(1).first;

      expect(result.valueOrNull, isNull);
    });

    test('Given no open library When a person is watched Then a missing-library failure is returned', () async {
      final result = await sut.watchPerson(1).first;

      expect(result.failureOrNull, isA<PeopleFailure>());
      expect((result.failureOrNull! as PeopleFailure).reason, AppFailureReason.noLibraryOpen);
    });

    test('Given a storage watch failure When a person is watched Then the read failure is mapped', () async {
      final error = StateError('watch person failed');
      await session.ensureOpen('test/fixtures');
      fakeStorage.watchPersonError = error;

      final result = await sut.watchPerson(1).first;

      expect(result.failureOrNull, isA<PeopleFailure>());
      final failure = result.failureOrNull! as PeopleFailure;
      expect(failure.reason, AppFailureReason.readPerson);
      expect(failure.cause, same(error));
      expect(failure.stackTrace, isNotNull);
    });
  });

  group("imageNeighboursFor", () {
    test('Given each image order When a person\'s images are listed Then order and mapping are applied', () async {
      await session.ensureOpen('test/fixtures');
      fakeStorage.personImages = const [_storedImage];

      for (final (order, storageOrder) in [
        (ImageOrder.name, ImageSortOrder.name),
        (ImageOrder.newest, ImageSortOrder.newest),
        (ImageOrder.oldest, ImageSortOrder.oldest),
      ]) {
        final result = await sut.imageNeighboursFor(1, 'A_Dal_2019_Fatal_Error_2019-02-16.jpg', order: order);

        expect(fakeStorage.lastImagesOrder, storageOrder);
        expect(result.valueOrNull, [_image]);
      }
    });

    test('Given no open library When neighbours are listed Then a missing-library failure is returned', () async {
      final result = await sut.imageNeighboursFor(1, 'A_Dal_2019_Fatal_Error_2019-02-16.jpg');

      expect(result.failureOrNull, isA<PeopleFailure>());
      expect((result.failureOrNull! as PeopleFailure).reason, AppFailureReason.noLibraryOpen);
    });

    test('Given a storage read failure When neighbours are listed Then the read failure is mapped', () async {
      final error = StateError('read images failed');
      await session.ensureOpen('test/fixtures');
      fakeStorage.imageNeighboursError = error;

      final result = await sut.imageNeighboursFor(1, 'A_Dal_2019_Fatal_Error_2019-02-16.jpg');

      expect(result.failureOrNull, isA<PeopleFailure>());
      final failure = result.failureOrNull! as PeopleFailure;
      expect(failure.reason, AppFailureReason.readPersonImages);
      expect(failure.cause, same(error));
      expect(failure.stackTrace, isNotNull);
    });
  });

  group("watchImagesFor", () {
    test('Given each image order When a person\'s images are watched Then order and mapping are applied', () async {
      await session.ensureOpen('test/fixtures');
      fakeStorage.personImages = const [_storedImage];

      for (final (order, storageOrder) in [
        (ImageOrder.name, ImageSortOrder.name),
        (ImageOrder.newest, ImageSortOrder.newest),
        (ImageOrder.oldest, ImageSortOrder.oldest),
      ]) {
        final result = await sut.watchImagesForPerson(1, order: order).first;

        expect(fakeStorage.lastWatchImagesOrder, storageOrder);
        expect(result.valueOrNull, [_image]);
      }
    });

    test('Given no open library When images are watched Then a missing-library failure is returned', () async {
      final result = await sut.watchImagesForPerson(1).first;

      expect(result.failureOrNull, isA<PeopleFailure>());
      expect((result.failureOrNull! as PeopleFailure).reason, AppFailureReason.noLibraryOpen);
    });

    test('Given a storage watch failure When images are watched Then the read failure is mapped', () async {
      final error = StateError('watch images failed');
      await session.ensureOpen('test/fixtures');
      fakeStorage.watchImagesForPersonError = error;

      final result = await sut.watchImagesForPerson(1).first;

      expect(result.failureOrNull, isA<PeopleFailure>());
      final failure = result.failureOrNull! as PeopleFailure;
      expect(failure.reason, AppFailureReason.readPersonImages);
      expect(failure.cause, same(error));
      expect(failure.stackTrace, isNotNull);
    });
  });

  group("rename", () {
    test('Given a person When it is renamed Then the name is forwarded', () async {
      await session.ensureOpen('test/fixtures');

      final result = await sut.rename(1, 'Alicia');

      expect(result.isOk, isTrue);
      expect(fakeStorage.renameCalls.single.personId, 1);
      expect(fakeStorage.renameCalls.single.name, 'Alicia');
    });

    test('Given no open library When a person is renamed Then a missing-library failure is returned', () async {
      final result = await sut.rename(1, 'Alicia');

      expect(result.failureOrNull, isA<PeopleFailure>());
      expect((result.failureOrNull! as PeopleFailure).reason, AppFailureReason.noLibraryOpen);
    });

    test('Given a storage rename failure When a person is renamed Then the failure is mapped', () async {
      final error = StateError('rename failed');
      await session.ensureOpen('test/fixtures');
      fakeStorage.renamePersonError = error;

      final result = await sut.rename(1, 'Alicia');

      expect(result.failureOrNull, isA<PeopleFailure>());
      final failure = result.failureOrNull! as PeopleFailure;
      expect(failure.reason, AppFailureReason.renamePerson);
      expect(failure.cause, same(error));
      expect(failure.stackTrace, isNotNull);
    });
  });

  group("setPinned", () {
    test('Given a person When it is pinned Then the pin is forwarded', () async {
      await session.ensureOpen('test/fixtures');

      final result = await sut.setPinned(1, true);

      expect(result.isOk, isTrue);
      expect(fakeStorage.pinnedCalls.single.personId, 1);
      expect(fakeStorage.pinnedCalls.single.pinned, isTrue);
    });

    test('Given no open library When a person is pinned Then a missing-library failure is returned', () async {
      final result = await sut.setPinned(1, true);

      expect(result.failureOrNull, isA<PeopleFailure>());
      expect((result.failureOrNull! as PeopleFailure).reason, AppFailureReason.noLibraryOpen);
    });

    test('Given a storage pin failure When a person is pinned Then the failure is mapped', () async {
      final error = StateError('pin failed');
      await session.ensureOpen('test/fixtures');
      fakeStorage.setPinnedError = error;

      final result = await sut.setPinned(1, true);

      expect(result.failureOrNull, isA<PeopleFailure>());
      final failure = result.failureOrNull! as PeopleFailure;
      expect(failure.reason, AppFailureReason.setPinned);
      expect(failure.cause, same(error));
      expect(failure.stackTrace, isNotNull);
    });
  });

  group("setAvatar", () {
    test('Given a person When an avatar is set Then the face id is forwarded', () async {
      await session.ensureOpen('test/fixtures');

      final result = await sut.setAvatar(1, 9);

      expect(result.isOk, isTrue);
      expect(fakeStorage.avatarCalls.single.personId, 1);
      expect(fakeStorage.avatarCalls.single.faceId, 9);
    });

    test('Given an avatar When it is cleared Then null is forwarded', () async {
      await session.ensureOpen('test/fixtures');

      final result = await sut.setAvatar(1, null);

      expect(result.isOk, isTrue);
      expect(fakeStorage.avatarCalls.single.faceId, isNull);
    });

    test('Given no open library When an avatar is set Then a missing-library failure is returned', () async {
      final result = await sut.setAvatar(1, 9);

      expect(result.failureOrNull, isA<PeopleFailure>());
      expect((result.failureOrNull! as PeopleFailure).reason, AppFailureReason.noLibraryOpen);
    });

    test('Given a storage avatar failure When an avatar is set Then the failure is mapped', () async {
      final error = StateError('avatar failed');
      await session.ensureOpen('test/fixtures');
      fakeStorage.setAvatarError = error;

      final result = await sut.setAvatar(1, 9);

      expect(result.failureOrNull, isA<PeopleFailure>());
      final failure = result.failureOrNull! as PeopleFailure;
      expect(failure.reason, AppFailureReason.setAvatar);
      expect(failure.cause, same(error));
      expect(failure.stackTrace, isNotNull);
    });
  });

  group("assignFace", () {
    test('Given a face When it is assigned Then the face and person are forwarded', () async {
      await session.ensureOpen('test/fixtures');

      final result = await sut.assignFace(faceId: 12, personId: 3);

      expect(result.isOk, isTrue);
      expect(fakeStorage.assignFaceCalls.single.faceId, 12);
      expect(fakeStorage.assignFaceCalls.single.personId, 3);
    });

    test('Given no open library When a face is assigned Then a missing-library failure is returned', () async {
      final result = await sut.assignFace(faceId: 12, personId: 3);

      expect(result.failureOrNull, isA<PeopleFailure>());
      expect((result.failureOrNull! as PeopleFailure).reason, AppFailureReason.noLibraryOpen);
    });

    test('Given a storage assign failure When a face is assigned Then the failure is mapped', () async {
      final error = StateError('assign failed');
      await session.ensureOpen('test/fixtures');
      fakeStorage.assignFaceError = error;

      final result = await sut.assignFace(faceId: 12, personId: 3);

      expect(result.failureOrNull, isA<PeopleFailure>());
      final failure = result.failureOrNull! as PeopleFailure;
      expect(failure.reason, AppFailureReason.assignFace);
      expect(failure.cause, same(error));
      expect(failure.stackTrace, isNotNull);
    });
  });

  group("createPersonForFace", () {
    test('Given a face and name When a person is created Then the person is mapped', () async {
      await session.ensureOpen('test/fixtures');

      final result = await sut.createPersonForFace(faceId: 12, name: 'Hannah');

      final person = result.valueOrNull!;
      expect(person.id, 1);
      expect(person.name, 'Hannah');
      expect(person.isPinned, isTrue);
      expect(fakeStorage.createPersonCalls.single.faceId, 12);
      expect(fakeStorage.createPersonCalls.single.name, 'Hannah');
    });

    test('Given no open library When a person is created Then a missing-library failure is returned', () async {
      final result = await sut.createPersonForFace(faceId: 12, name: 'Hannah');

      expect(result.failureOrNull, isA<PeopleFailure>());
      expect((result.failureOrNull! as PeopleFailure).reason, AppFailureReason.noLibraryOpen);
    });

    test('Given a storage create failure When a person is created Then the failure is mapped', () async {
      final error = StateError('create failed');
      await session.ensureOpen('test/fixtures');
      fakeStorage.createPersonError = error;

      final result = await sut.createPersonForFace(faceId: 12, name: 'Hannah');

      expect(result.failureOrNull, isA<PeopleFailure>());
      final failure = result.failureOrNull! as PeopleFailure;
      expect(failure.reason, AppFailureReason.createPersonForFace);
      expect(failure.cause, same(error));
      expect(failure.stackTrace, isNotNull);
    });
  });

  group("merge", () {
    test('Given people When they are merged Then every source and the target are forwarded', () async {
      await session.ensureOpen('test/fixtures');

      final result = await sut.merge(sourcePersonIds: [3, 2], targetPersonId: 1);

      expect(result.isOk, isTrue);
      expect(fakeStorage.mergeCalls.single.sources, [3, 2]);
      expect(fakeStorage.mergeCalls.single.target, 1);
    });

    test('Given no open library When people are merged Then a missing-library failure is returned', () async {
      final result = await sut.merge(sourcePersonIds: [2], targetPersonId: 1);

      expect(result.failureOrNull, isA<PeopleFailure>());
      expect((result.failureOrNull! as PeopleFailure).reason, AppFailureReason.noLibraryOpen);
    });

    test('Given a storage merge failure When people are merged Then the failure is mapped', () async {
      final error = StateError('merge failed');
      await session.ensureOpen('test/fixtures');
      fakeStorage.mergeError = error;

      final result = await sut.merge(sourcePersonIds: [2], targetPersonId: 1);

      expect(result.failureOrNull, isA<PeopleFailure>());
      final failure = result.failureOrNull! as PeopleFailure;
      expect(failure.reason, AppFailureReason.mergePeople);
      expect(failure.cause, same(error));
      expect(failure.stackTrace, isNotNull);
    });
  });
}

const _alice = Person(
  id: 1,
  name: 'Alice',
  isPinned: true,
  createdAt: 1,
  updatedAt: 2,
  avatar: Avatar(
    faceId: 9,
    imageRelativePath: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
    box: BoxOnImage(x1: 10, y1: 20, x2: 110, y2: 120),
    imageWidth: 800,
    imageHeight: 600,
  ),
);

final _aliceDomain = PersonSummary(
  id: 1,
  name: 'Alice',
  isPinned: true,
  avatar: PersonAvatar(
    faceId: 9,
    relativePath: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
    box: ImageBox(x1: 10, y1: 20, x2: 110, y2: 120),
    imageWidth: 800,
    imageHeight: 600,
  ),
);

const _bob = Person(id: 2, name: 'Bob', isPinned: false, createdAt: 3, updatedAt: 4);

const _bobDomain = PersonSummary(id: 2, name: 'Bob', isPinned: false);

const _storedImage = StoredImage(
  id: 7,
  relativePath: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
  width: 800,
  height: 600,
  sizeBytes: 1200,
  mtimeMs: 5,
  lastSeenAt: 6,
  faceCount: 2,
  processedAt: 7,
);

const _image = LibraryImage(
  relativePath: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
  name: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
  subdirectory: '',
  sizeBytes: 1200,
  mtimeMs: 5,
  width: 800,
  height: 600,
  faceCount: 2,
  outcome: ImageProcessed(),
);
