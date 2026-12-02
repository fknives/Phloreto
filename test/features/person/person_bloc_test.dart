import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/person/person_bloc.dart';

import '../../support/people_fakes.dart';

void main() {
  late FakePeopleRepository repository;
  late PersonBloc sut;

  Future<void> start() async {
    final loaded = sut.stream.firstWhere((state) => !state.loading && !state.imagesLoading);
    sut.add(const PersonStarted());
    await loaded;
    await pumpEventQueue();
  }

  setUp(() {
    repository = FakePeopleRepository(person: _alice, images: _images);
    sut = PersonBloc(personId: 1, repository: repository);
  });

  tearDown(() async {
    await sut.close();
    await repository.dispose();
  });

  group('start', () {
    test('Given a person and gallery When started Then the person is loaded and the gallery is name-sorted', () async {
      await start();

      expect(sut.state.person, _alice);
      expect(sut.state.loading, isFalse);
      expect(sut.state.imagesLoading, isFalse);
      expect(sut.state.images, _nameSortedImages);
      expect(repository.watchPersonCalls, 1);
      expect(repository.watchImagesCalls, 1);
    });

    test('Given the person resolves before their images When started Then the gallery stays loading', () async {
      final imagesGate = Completer<void>();
      repository.imagesGate = imagesGate.future;
      addTearDown(() {
        if (!imagesGate.isCompleted) imagesGate.complete();
      });

      sut.add(const PersonStarted());
      await sut.stream.firstWhere((state) => state.person != null);
      await pumpEventQueue();

      expect(sut.state.person, _alice);
      expect(sut.state.loading, isFalse);
      expect(sut.state.imagesLoading, isTrue);
      expect(sut.state.images, isEmpty);

      imagesGate.complete();
      await sut.stream.firstWhere((state) => !state.imagesLoading);
      await pumpEventQueue();

      expect(sut.state.images, _nameSortedImages);
      expect(sut.state.imagesLoading, isFalse);
    });

    test('Given no matching person When started Then a not-found failure is reported', () async {
      repository.person = null;

      await start();

      expect(sut.state.person, isNull);
      expect(sut.state.failure, isA<NotFoundFailure>());
      expect((sut.state.failure! as NotFoundFailure).reason, AppFailureReason.personNoLongerExists);
    });

    test('Given a person read failure When started Then the failure is stored', () async {
      repository.personFailure = PeopleFailure(AppFailureReason.readPerson);

      await start();

      expect(sut.state.person, isNull);
      expect(sut.state.failure, isA<PeopleFailure>());
      expect((sut.state.failure! as PeopleFailure).reason, AppFailureReason.readPerson);
    });

    test('Given an image read failure When started Then the failure stays alongside the loaded person', () async {
      repository.imagesFailure = PeopleFailure(AppFailureReason.readPersonImages);

      await start();

      expect(sut.state.person, _alice);
      expect(sut.state.imagesFailure, isA<PeopleFailure>());
      expect((sut.state.imagesFailure! as PeopleFailure).reason, AppFailureReason.readPersonImages);
      expect(sut.state.images, isEmpty);
    });
  });

  group('retry', () {
    test('Given a person read failure When retried Then the person and gallery are reloaded', () async {
      repository.personFailure = PeopleFailure(AppFailureReason.readPerson);
      final failed = sut.stream.firstWhere((state) => state.failure != null);
      sut.add(const PersonStarted());
      await failed;
      await pumpEventQueue();

      repository
        ..personFailure = null
        ..person = _alice;
      final loaded = sut.stream.firstWhere((state) => state.person != null);
      sut.add(const PersonRetryRequested());
      await loaded;
      await pumpEventQueue();

      expect(sut.state.failure, isNull);
      expect(sut.state.person, _alice);
      expect(repository.watchPersonCalls, 2);
      expect(repository.watchImagesCalls, 2);
    });
  });

  group('loaded person', () {
    setUp(start);

    group('rename', () {
      test('Given a loaded person When renamed Then the new name is pinned', () async {
        final renamed = sut.stream.firstWhere((state) => !state.renaming && state.person?.name == 'Hannah');
        sut.add(const PersonRenameRequested('Hannah'));
        await renamed;
        await pumpEventQueue();

        expect(repository.renameCalls, [(1, 'Hannah')]);
        expect(sut.state.person, _alice.copyWith(name: 'Hannah', isPinned: true));
        expect(sut.state.renameFailure, isNull);
      });

      test('Given a loaded person When the name is cleared Then the pin is kept', () async {
        sut.add(const PersonRenameRequested(null));
        await pumpEventQueue();

        expect(repository.renameCalls, [(1, null)]);
        expect(sut.state.person, _clearedAlice);
      });

      test('Given the loaded name When an unchanged name is submitted Then the repository is not called', () async {
        sut.add(const PersonRenameRequested(' Alice '));
        await pumpEventQueue();

        expect(repository.renameCalls, isEmpty);
      });

      test('Given a rename failure When renamed Then the failure is stored', () async {
        repository.renameFailure = PeopleFailure(AppFailureReason.renamePerson);

        sut.add(const PersonRenameRequested('Hannah'));
        await pumpEventQueue();

        expect(sut.state.person, _alice);
        expect(sut.state.renaming, isFalse);
        expect(sut.state.renameFailure, isA<PeopleFailure>());
        expect((sut.state.renameFailure! as PeopleFailure).reason, AppFailureReason.renamePerson);
      });

      test('Given a rename failure When the failure is shown Then it is cleared', () async {
        repository.renameFailure = PeopleFailure(AppFailureReason.renamePerson);
        sut.add(const PersonRenameRequested('Hannah'));
        await pumpEventQueue();
        expect(sut.state.renameFailure, isNotNull);

        sut.add(const PersonRenameFailureShown());
        await pumpEventQueue();

        expect(sut.state.renameFailure, isNull);
      });
    });

    group('pin', () {
      test('Given a pinned person When unpinned Then the pin is removed', () async {
        final unpinned = sut.stream.firstWhere((state) => !state.pinning && state.person?.isPinned == false);
        sut.add(const PersonPinRequested(false));
        await unpinned;
        await pumpEventQueue();

        expect(repository.pinCalls, [(1, false)]);
        expect(sut.state.person, _alice.copyWith(isPinned: false));
        expect(sut.state.pinFailure, isNull);
      });

      test('Given a pin failure When unpinned Then the failure is stored', () async {
        repository.pinFailure = PeopleFailure(AppFailureReason.setPinned);

        sut.add(const PersonPinRequested(false));
        await pumpEventQueue();

        expect(sut.state.person, _alice);
        expect(sut.state.pinning, isFalse);
        expect(sut.state.pinFailure, isA<PeopleFailure>());
        expect((sut.state.pinFailure! as PeopleFailure).reason, AppFailureReason.setPinned);
      });

      test('Given a pin failure When the failure is shown Then it is cleared', () async {
        repository.pinFailure = PeopleFailure(AppFailureReason.setPinned);
        sut.add(const PersonPinRequested(false));
        await pumpEventQueue();
        expect(sut.state.pinFailure, isNotNull);

        sut.add(const PersonPinFailureShown());
        await pumpEventQueue();

        expect(sut.state.pinFailure, isNull);
      });
    });

    group('sort changed', () {
      test('Given name order When the sort changes to newest Then the gallery reloads in that order', () async {
        expect(repository.lastOrder, ImageOrder.name);

        final newest = sut.stream.firstWhere((state) => state.order == ImageOrder.newest && !state.imagesLoading);
        sut.add(const PersonSortChanged(ImageOrder.newest));
        await newest;
        await pumpEventQueue();

        expect(repository.lastOrder, ImageOrder.newest);
        expect(sut.state.images, _images);
      });
    });

    group('close', () {
      test('Given a loaded person When the bloc closes Then the watch subscriptions are cancelled', () async {
        expect(repository.personUpdates.hasListener, isTrue);
        expect(repository.imageUpdates.hasListener, isTrue);

        await sut.close();

        expect(repository.personUpdates.hasListener, isFalse);
        expect(repository.imageUpdates.hasListener, isFalse);
      });
    });

    group('updates', () {
      test('Given a loaded person When storage emits updates Then the person and gallery are replaced', () async {
        repository
          ..person = _hannah
          ..images = _updatedImages;

        repository.personUpdates.add(Ok(repository.person));
        repository.imageUpdates.add(Ok(repository.images));
        await pumpEventQueue();

        expect(sut.state.person, _hannah);
        expect(sut.state.images, _updatedImages);
      });
    });
  });
}

const _alice = PersonSummary(id: 1, name: 'Alice', isPinned: true);
const _clearedAlice = PersonSummary(id: 1, name: null, isPinned: true);
const _hannah = PersonSummary(id: 1, name: 'Hannah', isPinned: true);

const _images = [
  LibraryImage(
    relativePath: 'Fatal_Error_2020.jpg',
    name: 'Fatal_Error_2020.jpg',
    subdirectory: '',
    sizeBytes: 1,
    mtimeMs: 2,
    width: 800,
    height: 1200,
  ),
  LibraryImage(
    relativePath: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
    name: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
    subdirectory: '',
    sizeBytes: 1,
    mtimeMs: 1,
    width: 1200,
    height: 800,
  ),
];

final _nameSortedImages = [_images[1], _images[0]];

const _updatedImages = [
  LibraryImage(
    relativePath: 'c.png',
    name: 'c.png',
    subdirectory: '',
    sizeBytes: 1,
    mtimeMs: 3,
    width: 1000,
    height: 1000,
  ),
];
