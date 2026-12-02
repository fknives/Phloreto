import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/viewer/viewer_bloc.dart';

import '../../support/image_fakes.dart';
import '../../support/library_fakes.dart';
import '../../support/people_fakes.dart';
import '../../support/photos_fixtures.dart';
import '../../support/preferences_fakes.dart';

void main() {
  late FakeImageRepository images;
  late FakePeopleRepository people;
  late FakeLibraryRepository library;
  late FakePreferencesRepository preferences;
  late ViewerBloc sut;

  Future<void> start() async {
    final loaded = sut.stream.firstWhere((state) => !state.loading);
    sut.add(const ViewerStarted());
    await loaded;
    await pumpEventQueue();
  }

  setUp(() {
    images = FakeImageRepository(faces: _faces);
    people = FakePeopleRepository();
    library = FakeLibraryRepository(snapshot: photosSnapshot);
    preferences = FakePreferencesRepository();
    sut = ViewerBloc(
      relativePath: _imagePath,
      scope: const LibraryScope(),
      details: GetImageDetails(library, people),
      images: images,
      people: people,
      preferences: preferences,
    );
  });

  tearDown(() async {
    await sut.close();
    await images.dispose();
    await library.dispose();
  });

  group('start', () {
    test('Given a library image When started Then the image, faces and neighbours are loaded', () async {
      await start();

      expect(images.watchCalls, 1);
      expect(sut.state.image, _image);
      expect(sut.state.faces, _faces);
      expect(sut.state.previousPath, 'A_Dal_2019_Fatal_Error_2019-02-16.jpg');
      expect(sut.state.nextPath, 'Fatal_Error_es_Beck_Zoli.jpg');
      expect(sut.state.loading, isFalse);
    });

    test('Given no open library When started Then a read-image failure is stored', () async {
      library.emit(null);

      await start();

      expect(sut.state.image, isNull);
      expect(sut.state.failure, isA<ImageFailure>());
      expect((sut.state.failure! as ImageFailure).reason, AppFailureReason.noLibraryOpen);
    });

    test('Given a missing image When started Then a read-image failure is stored', () async {
      library.emit(emptyPhotosSnapshot);

      await start();

      expect(sut.state.image, isNull);
      expect(sut.state.failure, isA<ImageFailure>());
      expect((sut.state.failure! as ImageFailure).reason, AppFailureReason.readImage);
    });
  });

  group('retry', () {
    test('Given a missing image When the library updates and retry runs Then the image loads', () async {
      library.emit(emptyPhotosSnapshot);
      await start();
      expect(sut.state.failure, isNotNull);

      library.emit(photosSnapshot);
      final loaded = sut.stream.firstWhere((state) => state.image != null);
      sut.add(const ViewerRetryRequested());
      await loaded;
      await pumpEventQueue();

      expect(sut.state.image, _image);
      expect(sut.state.faces, _faces);
    });

    test('Given open details When the library updates and retry runs Then details stay open', () async {
      library.emit(emptyPhotosSnapshot);
      await start();
      sut.add(const ViewerToggleDetails());
      await pumpEventQueue();
      expect(sut.state.detailsOpen, isTrue);

      library.emit(photosSnapshot);
      final loaded = sut.stream.firstWhere((state) => state.image != null);
      sut.add(const ViewerRetryRequested());
      await loaded;
      await pumpEventQueue();

      expect(sut.state.detailsOpen, isTrue);
      expect(preferences.imageDetailsOpen, isTrue);
    });
  });

  group('details', () {
    test('Given a stored open details preference When a viewer starts Then details stay open', () async {
      await sut.close();
      sut = ViewerBloc(
        relativePath: _imagePath,
        scope: const LibraryScope(),
        details: GetImageDetails(library, people),
        images: images,
        people: people,
        preferences: FakePreferencesRepository(imageDetailsOpen: true),
      );

      await start();

      expect(sut.state.detailsOpen, isTrue);
    });

    test('Given closed details When toggled Then details open and the preference is stored', () async {
      await start();
      expect(sut.state.detailsOpen, isFalse);

      sut.add(const ViewerToggleDetails());
      await pumpEventQueue();

      expect(sut.state.detailsOpen, isTrue);
      expect(preferences.imageDetailsOpen, isTrue);
    });

    test(
      'Given open details and a highlighted face When toggled Then details close and the highlight clears',
      () async {
        await start();
        sut.add(const ViewerToggleDetails());
        sut.add(const ViewerFaceHighlighted(10));
        await pumpEventQueue();

        sut.add(const ViewerToggleDetails());
        await pumpEventQueue();

        expect(sut.state.detailsOpen, isFalse);
        expect(preferences.imageDetailsOpen, isFalse);
        expect(sut.state.highlightedFaceId, isNull);
      },
    );
  });

  group('loaded image', () {
    setUp(start);

    group('face highlighted', () {
      test('Given a loaded image When a face is highlighted Then its id is stored', () async {
        sut.add(const ViewerFaceHighlighted(10));
        await pumpEventQueue();

        expect(sut.state.highlightedFaceId, 10);
      });

      test('Given a highlighted face When it is cleared Then the highlight is removed', () async {
        sut.add(const ViewerFaceHighlighted(10));
        await pumpEventQueue();

        sut.add(const ViewerFaceHighlighted(null));
        await pumpEventQueue();

        expect(sut.state.highlightedFaceId, isNull);
      });
    });

    group('face unhighlighted', () {
      test('Given a highlighted face When a stale row unhighlights Then the owner is unchanged', () async {
        sut.add(const ViewerFaceHighlighted(10));
        await pumpEventQueue();

        sut.add(const ViewerFaceUnhighlighted(11));
        await pumpEventQueue();

        expect(sut.state.highlightedFaceId, 10);
      });

      test('Given a highlighted face When that row unhighlights Then the highlight is cleared', () async {
        sut.add(const ViewerFaceHighlighted(10));
        await pumpEventQueue();

        sut.add(const ViewerFaceUnhighlighted(10));
        await pumpEventQueue();

        expect(sut.state.highlightedFaceId, isNull);
      });
    });

    group('face updates', () {
      test('Given a loaded image When faces are emitted Then the face list is replaced', () async {
        images.emit(const Ok([_newFace]));
        await pumpEventQueue();

        expect(sut.state.faces, const [_newFace]);
      });

      test('Given a loaded image When the face watch errors Then the failure stays alongside the image', () async {
        images.updates.addError(StateError('watch failed'));
        await pumpEventQueue();

        expect(sut.state.image, _image);
        expect(sut.state.facesFailure, isA<ImageFailure>());
        expect((sut.state.facesFailure! as ImageFailure).reason, AppFailureReason.readFaces);
      });

      test('Given a loaded image When a face watch fails Then the failure stays alongside the image', () async {
        images.emit(Err(ImageFailure(AppFailureReason.readFaces)));
        await pumpEventQueue();

        expect(sut.state.image, _image);
        expect(sut.state.facesFailure, isA<ImageFailure>());
        expect((sut.state.facesFailure! as ImageFailure).reason, AppFailureReason.readFaces);
      });
    });

    group('set avatar', () {
      test('Given a loaded image When a face is set as the avatar Then the person is updated', () async {
        sut.add(const ViewerSetAvatarRequested(10));
        await pumpEventQueue();

        expect(people.setAvatarCalls, [(1, 10)]);
        expect(sut.state.actionFailure, isNull);
      });

      test('Given an avatar failure When a face is set as the avatar Then the failure is stored', () async {
        people.setAvatarFailure = PeopleFailure(AppFailureReason.setAvatar);

        sut.add(const ViewerSetAvatarRequested(10));
        await pumpEventQueue();

        expect(sut.state.actionFailure, isA<PeopleFailure>());
        expect((sut.state.actionFailure! as PeopleFailure).reason, AppFailureReason.setAvatar);
      });

      test('Given an avatar failure When the failure is shown Then it is cleared', () async {
        people.setAvatarFailure = PeopleFailure(AppFailureReason.setAvatar);
        sut.add(const ViewerSetAvatarRequested(10));
        await pumpEventQueue();
        expect(sut.state.actionFailure, isNotNull);

        sut.add(const ViewerActionErrorShown());
        await pumpEventQueue();

        expect(sut.state.actionFailure, isNull);
      });
    });
  });
}

const _imagePath = 'Fatal_Error_2020.jpg';
final _image = photosSnapshot.images[1];

const _alice = PersonSummary(id: 1, name: 'Alice', isPinned: true);
const _bob = PersonSummary(id: 2, name: 'Bob', isPinned: false);

const _faces = [
  FaceDetails(
    id: 10,
    imageRelativePath: _imagePath,
    box: ImageBox(x1: 10, y1: 20, x2: 110, y2: 180),
    score: 0.99,
    person: _alice,
  ),
  FaceDetails(
    id: 11,
    imageRelativePath: _imagePath,
    box: ImageBox(x1: 210, y1: 40, x2: 310, y2: 200),
    score: 0.95,
    person: _bob,
  ),
  FaceDetails(id: 12, imageRelativePath: _imagePath, box: ImageBox(x1: 410, y1: 60, x2: 510, y2: 220), score: 0.9),
];

const _newFace = FaceDetails(
  id: 12,
  imageRelativePath: _imagePath,
  box: ImageBox(x1: 0, y1: 0, x2: 10, y2: 10),
  score: 0.8,
);
