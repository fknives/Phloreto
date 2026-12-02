import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/photos/photos_bloc.dart';

import '../../support/library_fakes.dart';
import '../../support/photos_fixtures.dart';

void main() {
  late FakeLibraryRepository repository;
  late PhotosBloc sut;

  setUp(() {
    repository = FakeLibraryRepository(snapshot: photosSnapshot);
    sut = PhotosBloc(repository);
  });

  tearDown(() async {
    await sut.close();
    await repository.dispose();
  });

  group('start', () {
    test('Given a repository snapshot When started Then the newest images are emitted', () async {
      sut.add(const PhotosStarted());
      await pumpEventQueue();

      expect(sut.state.sort, PhotosSort.newest);
      expect(sut.state.snapshot, photosSnapshot);
      expect(sut.state.images, _newestImages);
    });
  });

  group('loaded photos', () {
    setUp(() async {
      sut.add(const PhotosStarted());
      await pumpEventQueue();
    });

    group('sort changed', () {
      test('Given the newest sort When sort changes to name Then the images reorder by name', () async {
        sut.add(const PhotosSortChanged(PhotosSort.name));
        await pumpEventQueue();

        expect(sut.state.sort, PhotosSort.name);
        expect(sut.state.images, _nameSortedOrder);
      });
    });

    group('updates', () {
      test('Given unchanged ordering keys When an update arrives Then the current order is preserved', () async {
        final updated = photosSnapshot.copyWith(
          images: [
            for (final image in photosSnapshot.images)
              image.copyWith(faceCount: image.faceCount + 1, outcome: const ImageProcessed()),
          ],
        );

        repository.emit(updated);
        await pumpEventQueue();

        expect(sut.state.images, updated.images);
      });

      test('Given a changed ordering key When an update arrives Then the images are re-sorted', () async {
        final updated = photosSnapshot.copyWith(
          images: [
            for (final image in photosSnapshot.images)
              image.relativePath == 'Fatal_Error_2020.face2.jpg' ? image.copyWith(mtimeMs: 100) : image,
          ],
        );

        repository.emit(updated);
        await pumpEventQueue();

        expect(sut.state.images, PhotosSort.newest.sortImages(updated.images));
      });

      test('Given loaded photos When the repository closes Then the snapshot and images clear', () async {
        await repository.close();
        await pumpEventQueue();

        expect(sut.state.snapshot, isNull);
        expect(sut.state.images, isEmpty);
      });
    });
  });
}

final _newestImages = PhotosSort.newest.sortImages(photosSnapshot.images);
final _nameSortedOrder = PhotosSort.name.sortImages(photosSnapshot.images);
