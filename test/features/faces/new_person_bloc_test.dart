import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/faces/new_person_bloc.dart';

import '../../support/image_fakes.dart';
import '../../support/library_fakes.dart';
import '../../support/people_fakes.dart';
import '../../support/photos_fixtures.dart';

void main() {
  late FakePeopleRepository people;
  late FakeImageRepository images;
  late FakeLibraryRepository library;
  late NewPersonBloc sut;

  setUp(() {
    people = FakePeopleRepository(createResult: const Ok(_created));
    images = FakeImageRepository(faces: [_face()]);
    library = FakeLibraryRepository(snapshot: photosSnapshot);
    sut = NewPersonBloc(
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
    test('Given a face in the library When started Then the face is loaded and creation is disabled', () async {
      sut.add(const NewPersonStarted());
      await pumpEventQueue();

      expect(sut.state.loading, isFalse);
      expect(sut.state.image, photosSnapshot.images.first);
      expect(sut.state.face, _face());
      expect(sut.state.canCreate, isFalse);
    });

    test('Given no matching face When started Then a not-found failure is reported', () async {
      images.result = const Ok(<FaceDetails>[]);

      sut.add(const NewPersonStarted());
      await pumpEventQueue();

      expect(sut.state.loadFailure, isA<NotFoundFailure>());
      expect((sut.state.loadFailure! as NotFoundFailure).reason, AppFailureReason.faceNoLongerExists);
      expect(sut.state.loading, isFalse);
    });

    test('Given an image missing from the library When started Then a not-found failure is reported', () async {
      library.emit(emptyPhotosSnapshot);

      sut.add(const NewPersonStarted());
      await pumpEventQueue();

      expect(sut.state.loadFailure, isA<NotFoundFailure>());
      expect((sut.state.loadFailure! as NotFoundFailure).reason, AppFailureReason.imageNoLongerInLibrary);
      expect(sut.state.loading, isFalse);
    });
  });

  group('retry', () {
    test('Given a missing face When retried after the faces update Then the face loads', () async {
      images.result = const Ok(<FaceDetails>[]);
      sut.add(const NewPersonStarted());
      await pumpEventQueue();
      expect(sut.state.loadFailure, isA<NotFoundFailure>());

      images.result = Ok([_face()]);
      final loaded = sut.stream.firstWhere((state) => state.face != null);
      sut.add(const NewPersonRetryRequested());
      await loaded;
      await pumpEventQueue();

      expect(sut.state.face, _face());
      expect(sut.state.loadFailure, isNull);
    });

    test('Given a loaded face When the face watch errors Then the read failure is stored', () async {
      sut.add(const NewPersonStarted());
      await pumpEventQueue();

      images.updates.addError(StateError('watch failed'));
      await pumpEventQueue();

      expect(sut.state.loadFailure, isA<ImageFailure>());
      expect((sut.state.loadFailure! as ImageFailure).reason, AppFailureReason.readFaces);
    });
  });

  group('loaded face', () {
    setUp(() async {
      sut.add(const NewPersonStarted());
      await pumpEventQueue();
    });

    group('name changed', () {
      test('Given a loaded face When a blank name is entered Then creation stays disabled', () async {
        sut.add(const NewPersonNameChanged('   '));
        await pumpEventQueue();

        expect(sut.state.canCreate, isFalse);
      });

      test('Given a loaded face When a non-blank name is entered Then creation is enabled', () async {
        sut.add(const NewPersonNameChanged(' Hannah '));
        await pumpEventQueue();

        expect(sut.state.name, ' Hannah ');
        expect(sut.state.canCreate, isTrue);
      });

      test('Given a submit failure When the name changes Then the failure is cleared', () async {
        people.createResult = Err(PeopleFailure(AppFailureReason.createPersonForFace));
        sut.add(const NewPersonNameChanged('Hannah'));
        await pumpEventQueue();
        sut.add(const NewPersonCreateRequested());
        await pumpEventQueue();
        expect(sut.state.submitFailure, isA<PeopleFailure>());

        sut.add(const NewPersonNameChanged('Hannah B'));
        await pumpEventQueue();

        expect(sut.state.submitFailure, isNull);
      });
    });

    group('create requested', () {
      test(
        'Given a valid name When creation is requested Then the trimmed name is forwarded and the created person is emitted',
        () async {
          sut.add(const NewPersonNameChanged(' Hannah '));
          await pumpEventQueue();
          sut.add(const NewPersonCreateRequested());
          await pumpEventQueue();

          expect(people.createCalls.single, (faceId: 7, name: 'Hannah'));
          expect(sut.state.created, _created);
          expect(sut.state.submitting, isFalse);
        },
      );

      test(
        'Given a failing repository When creation is requested Then the name is kept and the failure is stored',
        () async {
          people.createResult = Err(PeopleFailure(AppFailureReason.createPersonForFace));
          sut.add(const NewPersonNameChanged('Hannah'));
          await pumpEventQueue();
          sut.add(const NewPersonCreateRequested());
          await pumpEventQueue();

          expect(sut.state.submitFailure, isA<PeopleFailure>());
          expect(sut.state.name, 'Hannah');
          expect(sut.state.created, isNull);
        },
      );
    });
  });
}

const _imagePath = 'A_Dal_2019_Fatal_Error_2019-02-16.jpg';
const _box = ImageBox(x1: 0, y1: 0, x2: 10, y2: 10);
const _created = PersonSummary(id: 42, name: 'Hannah', isPinned: true);

FaceDetails _face() {
  return const FaceDetails(id: 7, imageRelativePath: _imagePath, box: _box, score: 0.9);
}
