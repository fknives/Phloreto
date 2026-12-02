import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/faces/reassign_bloc.dart';

import '../../support/image_fakes.dart';
import '../../support/library_fakes.dart';
import '../../support/people_fakes.dart';
import '../../support/photos_fixtures.dart';

void main() {
  late FakePeopleRepository people;
  late FakeImageRepository images;
  late FakeLibraryRepository library;
  late ReassignBloc sut;

  setUp(() {
    people = FakePeopleRepository(people: _people);
    images = FakeImageRepository(faces: [_face()]);
    library = FakeLibraryRepository(snapshot: photosSnapshot);
    sut = ReassignBloc(
      relativePath: _imagePath,
      faceId: 7,
      people: people,
      images: images,
      details: GetImageDetails(library, people),
    );
  });

  tearDown(() async {
    await sut.close();
    await images.dispose();
    await library.dispose();
  });

  group('start', () {
    test('Given an assigned face When started Then the face is loaded and the current owner is hidden', () async {
      sut.add(const ReassignStarted());
      await pumpEventQueue();

      expect(sut.state.loading, isFalse);
      expect(sut.state.face, _face());
      expect(sut.state.image, photosSnapshot.images.first);
      expect(sut.state.visiblePeople, [_bob, _carol]);
    });

    test('Given an unassigned face When started Then every person is visible', () async {
      images.result = Ok([_face(person: null)]);

      sut.add(const ReassignStarted());
      await pumpEventQueue();

      expect(sut.state.visiblePeople, _people);
    });

    test('Given no matching face When started Then a not-found failure is reported', () async {
      images.result = const Ok(<FaceDetails>[]);

      sut.add(const ReassignStarted());
      await pumpEventQueue();

      expect(sut.state.loadFailure, isA<NotFoundFailure>());
      expect((sut.state.loadFailure! as NotFoundFailure).reason, AppFailureReason.faceNoLongerExists);
      expect(sut.state.loading, isFalse);
    });

    test('Given a people read failure When started Then the failure is stored', () async {
      people.peopleResult = Err(PeopleFailure(AppFailureReason.readPeople));

      sut.add(const ReassignStarted());
      await pumpEventQueue();

      expect(sut.state.loadFailure, isA<PeopleFailure>());
      expect((sut.state.loadFailure! as PeopleFailure).reason, AppFailureReason.readPeople);
    });

    test('Given an image missing from the library When started Then a not-found failure is reported', () async {
      library.emit(emptyPhotosSnapshot);

      sut.add(const ReassignStarted());
      await pumpEventQueue();

      expect(sut.state.loadFailure, isA<NotFoundFailure>());
      expect((sut.state.loadFailure! as NotFoundFailure).reason, AppFailureReason.imageNoLongerInLibrary);
      expect(sut.state.loading, isFalse);
    });
  });

  group('retry', () {
    test('Given a missing face When retried after the faces update Then the face loads', () async {
      images.result = const Ok(<FaceDetails>[]);
      sut.add(const ReassignStarted());
      await pumpEventQueue();
      expect(sut.state.loadFailure, isA<NotFoundFailure>());

      images.result = Ok([_face()]);
      final loaded = sut.stream.firstWhere((state) => state.face != null);
      sut.add(const ReassignRetryRequested());
      await loaded;
      await pumpEventQueue();

      expect(sut.state.face, _face());
      expect(sut.state.loadFailure, isNull);
    });
  });

  group('loaded face', () {
    setUp(() async {
      sut.add(const ReassignStarted());
      await pumpEventQueue();
    });

    group('query changed', () {
      test('Given the loaded people When the query matches a name Then only that person is visible', () async {
        sut.add(const ReassignQueryChanged('bo'));
        await pumpEventQueue();

        expect(sut.state.visiblePeople, [_bob]);
      });

      test('Given a failed assignment When the query changes Then the failure is cleared', () async {
        people.assignResult = Err(PeopleFailure(AppFailureReason.assignFace));
        sut.add(const ReassignPersonSelected(2));
        await pumpEventQueue();
        sut.add(const ReassignConfirmationRequested());
        await pumpEventQueue();
        expect(sut.state.actionFailure, isA<PeopleFailure>());

        sut.add(const ReassignQueryChanged('bo'));
        await pumpEventQueue();

        expect(sut.state.actionFailure, isNull);
        expect(sut.state.selectedPersonId, 2);
      });
    });

    group('person selected', () {
      test('Given a loaded face When another person is selected Then that person is selected', () async {
        sut.add(const ReassignPersonSelected(2));
        await pumpEventQueue();

        expect(sut.state.selectedPersonId, 2);
        expect(sut.state.canAssign, isTrue);
      });

      test('Given Bob is selected When the current owner is selected Then Bob stays selected', () async {
        sut.add(const ReassignPersonSelected(2));
        await pumpEventQueue();

        sut.add(const ReassignPersonSelected(1));
        await pumpEventQueue();

        expect(sut.state.selectedPersonId, 2);
      });

      test('Given a selected person When that person is selected again Then the selection is cleared', () async {
        sut.add(const ReassignPersonSelected(2));
        await pumpEventQueue();

        sut.add(const ReassignPersonSelected(2));
        await pumpEventQueue();

        expect(sut.state.selectedPersonId, isNull);
        expect(sut.state.canAssign, isFalse);
      });
    });

    group('watch errors', () {
      test('Given a loaded face When the face watch errors Then the read failure is stored', () async {
        images.updates.addError(StateError('watch failed'));
        await pumpEventQueue();

        expect(sut.state.loadFailure, isA<PeopleFailure>());
        expect((sut.state.loadFailure! as PeopleFailure).reason, AppFailureReason.readPeople);
      });
    });

    group('confirmation requested', () {
      test('Given a selected person When confirmation is requested Then the owner is updated', () async {
        sut.add(const ReassignPersonSelected(2));
        await pumpEventQueue();
        sut.add(const ReassignConfirmationRequested());
        await pumpEventQueue();

        expect(people.assignCalls.single, (faceId: 7, personId: 2));
        expect(sut.state.face, _face(person: _bob));
        expect(sut.state.assignedTo, _bob);
        expect(sut.state.selectedPersonId, isNull);
        expect(sut.state.visiblePeople, [_alice, _carol]);
        expect(sut.state.submitting, isFalse);
      });

      test(
        'Given a failing repository When confirmation is requested Then the selection is kept and the failure is stored',
        () async {
          people.assignResult = Err(PeopleFailure(AppFailureReason.assignFace));
          sut.add(const ReassignPersonSelected(2));
          await pumpEventQueue();
          sut.add(const ReassignConfirmationRequested());
          await pumpEventQueue();

          expect(sut.state.actionFailure, isA<PeopleFailure>());
          expect((sut.state.actionFailure! as PeopleFailure).reason, AppFailureReason.assignFace);
          expect(sut.state.face, _face());
          expect(sut.state.assignedTo, isNull);
          expect(sut.state.selectedPersonId, 2);
        },
      );
    });
  });
}

const _imagePath = 'A_Dal_2019_Fatal_Error_2019-02-16.jpg';
const _alice = PersonSummary(id: 1, name: 'Alice', isPinned: true);
const _bob = PersonSummary(id: 2, name: 'Bob', isPinned: false);
const _carol = PersonSummary(id: 3, name: 'Carol', isPinned: false);
const _people = [_alice, _bob, _carol];
const _box = ImageBox(x1: 0, y1: 0, x2: 10, y2: 10);

FaceDetails _face({PersonSummary? person = _alice}) {
  return FaceDetails(id: 7, imageRelativePath: _imagePath, box: _box, score: 0.9, person: person);
}
