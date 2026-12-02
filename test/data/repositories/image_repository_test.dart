import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/data/repositories/image_repository_impl.dart';
import 'package:phloreto/data/sources/library_session.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/platform/noop_app_log.dart';
import 'package:phloreto_storage/phloreto_storage.dart' as storage;

import '../../support/fake_storage.dart';

void main() {
  late FakeStorage fakeStorage;
  late LibrarySession session;
  late ImageRepository sut;

  setUp(() {
    fakeStorage = FakeStorage();
    session = LibrarySession(openStorage: FakeStorageOpener(fakeStorage).call, log: NoopAppLog());
    addTearDown(session.close);
    addTearDown(fakeStorage.dispose);

    sut = ImageRepositoryImpl(session);
  });

  test('Given an open library with stored faces When faces are watched Then the person is mapped', () async {
    fakeStorage.faces = const [_storedFace];
    await session.ensureOpen('test/fixtures');

    final result = await sut.watchFaces('Fatal_Error_2020.jpg').first;

    expect(result.valueOrNull, [_expectedFace]);
  });

  test('Given an open library with an unassigned face When faces are watched Then the person stays null', () async {
    fakeStorage.faces = const [_storedUnassignedFace];
    await session.ensureOpen('test/fixtures');

    final result = await sut.watchFaces('Fatal_Error_2020.jpg').first;

    expect(result.valueOrNull, [_expectedUnassignedFace]);
  });

  test('Given no open library When faces are watched Then a missing-library failure is reported', () async {
    final result = await sut.watchFaces('Fatal_Error_2020.jpg').first;

    expect(result.failureOrNull, isA<ImageFailure>());
    expect((result.failureOrNull! as ImageFailure).reason, AppFailureReason.noLibraryOpen);
  });

  test('Given a storage watch failure When faces are watched Then the read failure is mapped', () async {
    final error = StateError('watch failed');
    fakeStorage.watchFacesError = error;
    await session.ensureOpen('test/fixtures');

    final result = await sut.watchFaces('Fatal_Error_2020.jpg').first;

    expect(result.failureOrNull, isA<ImageFailure>());
    final failure = result.failureOrNull! as ImageFailure;
    expect(failure.reason, AppFailureReason.readFaces);
    expect(failure.cause, same(error));
    expect(failure.stackTrace, isNotNull);
  });
}

const _storedFace = storage.StoredFace(
  id: 10,
  imageId: 1,
  box: storage.BoxOnImage(x1: 10, y1: 20, x2: 110, y2: 180),
  score: 0.99,
  createdAt: 0,
  updatedAt: 0,
  person: storage.Person(id: 1, name: 'Alice', isPinned: true, createdAt: 0, updatedAt: 0),
);

const _expectedFace = FaceDetails(
  id: 10,
  imageRelativePath: 'Fatal_Error_2020.jpg',
  box: ImageBox(x1: 10, y1: 20, x2: 110, y2: 180),
  score: 0.99,
  person: PersonSummary(id: 1, name: 'Alice', isPinned: true),
);

const _storedUnassignedFace = storage.StoredFace(
  id: 11,
  imageId: 1,
  box: storage.BoxOnImage(x1: 20, y1: 30, x2: 120, y2: 190),
  score: 0.87,
  createdAt: 0,
  updatedAt: 0,
);

const _expectedUnassignedFace = FaceDetails(
  id: 11,
  imageRelativePath: 'Fatal_Error_2020.jpg',
  box: ImageBox(x1: 20, y1: 30, x2: 120, y2: 190),
  score: 0.87,
);
