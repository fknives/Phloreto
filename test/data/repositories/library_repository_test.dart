import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/data/repositories/library_repository_impl.dart';
import 'package:phloreto/data/sources/sources.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/platform/noop_app_log.dart';
import 'package:phloreto_storage/phloreto_storage.dart';

import '../../support/fake_dimensions_reader.dart';
import '../../support/fake_storage.dart';
import '../../support/photos_fixtures.dart';

void main() {
  late FakeStorage fakeStorage;
  late FakeStorageOpener opener;
  late FakeDimensionsReader dimensions;
  late List<ImageFile> folderFiles;
  late Object? folderError;
  late LibraryRepository sut;

  setUp(() {
    fakeStorage = FakeStorage();
    opener = FakeStorageOpener(fakeStorage);
    dimensions = FakeDimensionsReader();
    folderFiles = [_file('A_Dal_2019_Fatal_Error_2019-02-16.jpg')];
    folderError = null;

    sut = LibraryRepositoryImpl(
      ImageFolderSource(
        walker: (folderPath, {recursive = true}) async {
          final error = folderError;
          if (error != null) throw error;
          return ImageFolder(
            rootPath: folderPath,
            recursive: recursive,
            files: folderFiles,
            unreadableDirectories: const [],
            elapsed: Duration.zero,
          );
        },
      ),
      LibrarySession(openStorage: opener.call, log: NoopAppLog()),
      watchDebounce: Duration.zero,
      dimensions: dimensions,
    );

    addTearDown(fakeStorage.dispose);
    addTearDown(sut.dispose);
  });

  group('open', () {
    test(
      'Given a folder manifest and stored rows When the library is opened Then the joined snapshot is emitted',
      () async {
        fakeStorage.plan = ScanPlan(
          pathsToScan: const [],
          images: [_stored('A_Dal_2019_Fatal_Error_2019-02-16.jpg', faceCount: 2)],
          missingImageIds: const [],
        );
        final expectedImage = LibraryImage(
          relativePath: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
          name: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
          subdirectory: '',
          sizeBytes: 100,
          faceCount: 2,
          width: 800,
          height: 600,
          mtimeMs: 1,
          outcome: ImageProcessed(),
        );

        final updates = <LibrarySnapshot?>[];
        final subscription = sut.updates.listen(updates.add);
        addTearDown(subscription.cancel);

        final result = await sut.open('/photos');
        await pumpEventQueue();

        expect(result.isOk, isTrue);
        expect(opener.calls, 1);
        expect(sut.snapshot?.imageCount, 1);
        expect(sut.snapshot?.images[0], expectedImage);
        expect(updates, [isA<LibrarySnapshot>()]);
      },
    );

    test('Given an unreadable folder When the library is opened Then the snapshot is cleared', () async {
      folderError = const FolderReadException('/missing', AppFailureReason.folderDoesNotExist);

      final result = await sut.open('/missing');

      expect(result.isErr, isTrue);
      expect(result.failureOrNull, isA<FolderFailure>());
      expect(sut.snapshot, isNull);
      expect(opener.calls, 0);
      expect(fakeStorage.planCalls, 0);
    });

    test('Given a storage open failure When the library is opened Then the database failure is mapped', () async {
      const error = StorageException('open failed');
      opener.error = error;

      final result = await sut.open('/photos');

      expect(result.failureOrNull, isA<StorageFailure>());
      final failure = result.failureOrNull! as StorageFailure;
      expect(failure.reason, AppFailureReason.couldNotOpenLibraryDatabase);
      expect(failure.cause, same(error));
      expect(failure.stackTrace, isNotNull);
      expect(sut.snapshot, isNull);
      expect(fakeStorage.planCalls, 0);
    });

    test('Given an unexpected open failure When the library is opened Then the prepare failure is mapped', () async {
      final error = StateError('prepare failed');
      opener.error = error;

      final result = await sut.open('/photos');

      expect(result.failureOrNull, isA<StorageFailure>());
      final failure = result.failureOrNull! as StorageFailure;
      expect(failure.reason, AppFailureReason.couldNotPrepareLibrary);
      expect(failure.cause, same(error));
      expect(failure.stackTrace, isNotNull);
      expect(sut.snapshot, isNull);
      expect(fakeStorage.planCalls, 0);
    });

    test('Given pending images When the library is opened Then progress covers scanning, opening and sizing', () async {
      fakeStorage.plan = const ScanPlan(
        pathsToScan: ['A_Dal_2019_Fatal_Error_2019-02-16.jpg'],
        images: [],
        missingImageIds: [],
      );
      dimensions.dimensions['/photos/A_Dal_2019_Fatal_Error_2019-02-16.jpg'] = const ImageDimensions(
        width: 800,
        height: 600,
      );
      final progress = <LibraryOpenProgress>[];

      await sut.open('/photos', onProgress: progress.add);

      expect(
        [for (final step in progress) step.phase],
        [
          LibraryOpenPhase.scanningFolder,
          LibraryOpenPhase.openingLibrary,
          LibraryOpenPhase.readingImageSizes,
          LibraryOpenPhase.readingImageSizes,
        ],
      );
      expect(progress[1].imagesFound, 1);
      expect(progress[2].waitingToScan, 1);
      expect((progress[2].completed, progress[2].total), (0, 1));
      expect((progress[3].completed, progress[3].total), (1, 1));
    });

    test('Given a reconciliation plan When the library is opened Then the plan is on the snapshot', () async {
      fakeStorage.plan = const ScanPlan(
        pathsToScan: ['A_Dal_2019_Fatal_Error_2019-02-16.jpg'],
        images: [],
        missingImageIds: [7, 8],
      );

      await sut.open('/photos');

      expect(sut.snapshot?.pendingScanPaths, ['A_Dal_2019_Fatal_Error_2019-02-16.jpg']);
      expect(sut.snapshot?.missingCount, 2);
    });
  });

  group('refresh', () {
    test('Given an open library When it is refreshed Then the folder and stored rows are read again', () async {
      fakeStorage.plan = ScanPlan(
        pathsToScan: const [],
        images: [_stored('A_Dal_2019_Fatal_Error_2019-02-16.jpg', faceCount: 2)],
        missingImageIds: const [],
      );
      await sut.open('/photos');

      final result = await sut.refresh();

      expect(result.isOk, isTrue);
      expect(fakeStorage.planCalls, 2);
      expect(sut.snapshot?.folderPath, '/photos');
    });

    test('Given a refresh without a progress listener When dimensions are read Then none are reported', () async {
      fakeStorage.plan = const ScanPlan(
        pathsToScan: ['A_Dal_2019_Fatal_Error_2019-02-16.jpg'],
        images: [],
        missingImageIds: [],
      );
      dimensions.dimensions['/photos/A_Dal_2019_Fatal_Error_2019-02-16.jpg'] = const ImageDimensions(
        width: 800,
        height: 600,
      );
      await sut.open('/photos');
      expect(dimensions.progressCalls, isEmpty);

      folderFiles = [_file('A_Dal_2019_Fatal_Error_2019-02-16.jpg', sizeBytes: 200)];
      dimensions.progressCalls.clear();
      await sut.refresh();

      expect(dimensions.progressCalls, isEmpty);
      expect(dimensions.calls.last, ['/photos/A_Dal_2019_Fatal_Error_2019-02-16.jpg']);
    });

    test('Given an open library When refreshes run concurrently Then they share one load', () async {
      fakeStorage.plan = ScanPlan(
        pathsToScan: const [],
        images: [_stored('A_Dal_2019_Fatal_Error_2019-02-16.jpg', faceCount: 2)],
        missingImageIds: const [],
      );
      await sut.open('/photos');

      final results = await Future.wait([sut.refresh(), sut.refresh()]);

      expect(results.every((result) => result.isOk), isTrue);
      expect(opener.calls, 1);
      expect(fakeStorage.planCalls, 2); // open + one shared refresh
    });

    test('Given no open library When it is refreshed Then a no-library failure is returned', () async {
      final result = await sut.refresh();

      expect(result.failureOrNull, isA<FolderFailure>());
      expect((result.failureOrNull! as FolderFailure).reason, AppFailureReason.noLibraryOpen);
      expect(opener.calls, 0);
      expect(fakeStorage.planCalls, 0);
    });

    test('Given an open library with a reconciliation plan When it is refreshed Then the plan is updated', () async {
      fakeStorage.plan = const ScanPlan(
        pathsToScan: ['A_Dal_2019_Fatal_Error_2019-02-16.jpg'],
        images: [],
        missingImageIds: [7, 8],
      );
      await sut.open('/photos');

      fakeStorage.plan = const ScanPlan(pathsToScan: [], images: [], missingImageIds: []);
      await sut.refresh();

      expect(sut.snapshot?.pendingScanPaths, isEmpty);
      expect(sut.snapshot?.missingCount, 0);
    });
  });

  group('close', () {
    test('Given an open library When it is closed Then the snapshot clears and null is emitted', () async {
      fakeStorage.plan = ScanPlan(
        pathsToScan: const [],
        images: [_stored('A_Dal_2019_Fatal_Error_2019-02-16.jpg', faceCount: 2)],
        missingImageIds: const [],
      );
      await sut.open('/photos');

      final updates = <LibrarySnapshot?>[];
      final subscription = sut.updates.listen(updates.add);
      addTearDown(subscription.cancel);
      final result = await sut.close();
      await pumpEventQueue();

      expect(result.isOk, isTrue);
      expect(fakeStorage.closeCalls, 1);
      expect(sut.snapshot, isNull);
      expect(updates, [null]);
    });

    test('Given a storage close failure When the library is closed Then the close failure is mapped', () async {
      const error = StorageException('close failed');
      fakeStorage.plan = ScanPlan(
        pathsToScan: const [],
        images: [_stored('A_Dal_2019_Fatal_Error_2019-02-16.jpg', faceCount: 2)],
        missingImageIds: const [],
      );
      await sut.open('/photos');
      fakeStorage.closeError = error;

      final result = await sut.close();

      expect(result.failureOrNull, isA<StorageFailure>());
      final failure = result.failureOrNull! as StorageFailure;
      expect(failure.reason, AppFailureReason.couldNotCloseLibrary);
      expect(failure.cause, same(error));
      expect(failure.stackTrace, isNotNull);
    });

    test('Given an unexpected close failure When the library is closed Then the close failure is mapped', () async {
      final error = StateError('close failed unexpectedly');
      fakeStorage.plan = ScanPlan(
        pathsToScan: const [],
        images: [_stored('A_Dal_2019_Fatal_Error_2019-02-16.jpg', faceCount: 2)],
        missingImageIds: const [],
      );
      await sut.open('/photos');
      fakeStorage.closeError = error;

      final result = await sut.close();

      expect(result.failureOrNull, isA<StorageFailure>());
      final failure = result.failureOrNull! as StorageFailure;
      expect(failure.reason, AppFailureReason.couldNotCloseLibrary);
      expect(failure.cause, same(error));
      expect(failure.stackTrace, isNotNull);
    });
  });

  group('updates', () {
    test('Given an open library When stored rows change Then the snapshot is rebuilt', () async {
      fakeStorage.plan = ScanPlan(
        pathsToScan: const [],
        images: [_stored('A_Dal_2019_Fatal_Error_2019-02-16.jpg', faceCount: 2)],
        missingImageIds: const [],
      );
      final expectedImage = LibraryImage(
        relativePath: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
        name: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
        subdirectory: '',
        sizeBytes: 100,
        faceCount: 3,
        width: 900,
        height: 700,
        mtimeMs: 1,
        outcome: ImageProcessed(),
      );

      await sut.open('/photos');

      fakeStorage.emitRows([_stored('A_Dal_2019_Fatal_Error_2019-02-16.jpg', width: 900, height: 700, faceCount: 3)]);
      await pumpEventQueue();

      expect(sut.snapshot?.images[0], expectedImage);
    });

    test('Given an open library When its storage watch errors Then the last snapshot is kept', () async {
      fakeStorage.plan = ScanPlan(
        pathsToScan: const [],
        images: [_stored('A_Dal_2019_Fatal_Error_2019-02-16.jpg', faceCount: 2)],
        missingImageIds: const [],
      );
      await sut.open('/photos');
      final before = sut.snapshot;

      fakeStorage.emitWatchError(StateError('watch failed'));
      await pumpEventQueue();

      expect(sut.snapshot, same(before));
    });

    test('Given an open library When its storage watch completes Then the last snapshot is kept', () async {
      fakeStorage.plan = ScanPlan(
        pathsToScan: const [],
        images: [_stored('A_Dal_2019_Fatal_Error_2019-02-16.jpg', faceCount: 2)],
        missingImageIds: const [],
      );
      await sut.open('/photos');
      final before = sut.snapshot;

      await fakeStorage.closeWatch();
      await pumpEventQueue();

      expect(sut.snapshot, same(before));
    });
  });

  group('dimensions', () {
    test(
      'Given a new file When the library is opened Then dimensions come from file metadata before the first snapshot',
      () async {
        folderFiles = [_file('A_Dal_2019_Fatal_Error_2019-02-16.jpg')];
        dimensions.dimensions['/photos/A_Dal_2019_Fatal_Error_2019-02-16.jpg'] = const ImageDimensions(
          width: 300,
          height: 600,
        );
        fakeStorage.plan = const ScanPlan(
          pathsToScan: ['A_Dal_2019_Fatal_Error_2019-02-16.jpg'],
          images: [],
          missingImageIds: [],
        );
        final expectedImage = LibraryImage(
          relativePath: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
          name: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
          subdirectory: '',
          sizeBytes: 100,
          faceCount: 0,
          width: 300,
          height: 600,
          mtimeMs: 1,
          outcome: ImageNotProcessed(),
        );

        await sut.open('/photos');

        expect(sut.snapshot!.images.single, expectedImage);
        expect(dimensions.calls, [
          ['/photos/A_Dal_2019_Fatal_Error_2019-02-16.jpg'],
        ]);
      },
    );

    test(
      'Given a pending file with stored dimensions When the library is opened Then it is not probed again',
      () async {
        // A pipeline-only rescan keeps the dimensions the scanner already wrote.
        fakeStorage.plan = ScanPlan(
          pathsToScan: const ['A_Dal_2019_Fatal_Error_2019-02-16.jpg'],
          images: [_stored('A_Dal_2019_Fatal_Error_2019-02-16.jpg', width: 1, height: 2)],
          missingImageIds: const [],
        );
        final expectedImage = LibraryImage(
          relativePath: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
          name: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
          subdirectory: '',
          sizeBytes: 100,
          faceCount: 0,
          width: 1,
          height: 2,
          mtimeMs: 1,
          outcome: ImageProcessed(),
        );

        await sut.open('/photos');

        expect(dimensions.calls, isEmpty);
        expect(sut.snapshot!.images.single, expectedImage);
      },
    );

    test('Given a changed file When the library is opened Then its fresh dimensions win', () async {
      folderFiles = [_file('A_Dal_2019_Fatal_Error_2019-02-16.jpg', sizeBytes: 201, mtimeMs: 2)];
      dimensions.dimensions['/photos/A_Dal_2019_Fatal_Error_2019-02-16.jpg'] = const ImageDimensions(
        width: 100,
        height: 400,
      );
      fakeStorage.plan = ScanPlan(
        pathsToScan: const ['A_Dal_2019_Fatal_Error_2019-02-16.jpg'],
        images: [_stored('A_Dal_2019_Fatal_Error_2019-02-16.jpg')],
        missingImageIds: const [],
      );
      final expectedImage = LibraryImage(
        relativePath: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
        name: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
        subdirectory: '',
        sizeBytes: 201,
        faceCount: 0,
        width: 100,
        height: 400,
        mtimeMs: 2,
        outcome: ImageProcessed(),
      );

      await sut.open('/photos');

      expect(sut.snapshot!.images.single, expectedImage);
      expect(dimensions.calls, [
        ['/photos/A_Dal_2019_Fatal_Error_2019-02-16.jpg'],
      ]);
    });

    test('Given an unchanged pending file When the library is refreshed Then cached dimensions are reused', () async {
      folderFiles = [_file('A_Dal_2019_Fatal_Error_2019-02-16.jpg')];
      dimensions.dimensions['/photos/A_Dal_2019_Fatal_Error_2019-02-16.jpg'] = const ImageDimensions(
        width: 300,
        height: 600,
      );
      fakeStorage.plan = const ScanPlan(
        pathsToScan: ['A_Dal_2019_Fatal_Error_2019-02-16.jpg'],
        images: [],
        missingImageIds: [],
      );
      final expectedImage = LibraryImage(
        relativePath: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
        name: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
        subdirectory: '',
        sizeBytes: 100,
        faceCount: 0,
        width: 300,
        height: 600,
        mtimeMs: 1,
        outcome: ImageNotProcessed(),
      );

      await sut.open('/photos');
      await sut.refresh();

      expect(sut.snapshot!.images.single, expectedImage);
      expect(dimensions.calls, hasLength(1));
    });
  });

  group('debounced watch', () {
    late FakeStorage fakeStorage;
    late FakeStorageOpener opener;
    late FakeDimensionsReader dimensions;
    late LibraryRepositoryImpl sut;

    setUp(() {
      fakeStorage = FakeStorage(images: [_stored('A_Dal_2019_Fatal_Error_2019-02-16.jpg')]);
      opener = FakeStorageOpener(fakeStorage);
      dimensions = FakeDimensionsReader();
      sut = LibraryRepositoryImpl(
        ImageFolderSource(
          walker: (folderPath, {recursive = true}) async => ImageFolder(
            rootPath: folderPath,
            recursive: recursive,
            files: [_file('A_Dal_2019_Fatal_Error_2019-02-16.jpg')],
            unreadableDirectories: const [],
            elapsed: Duration.zero,
          ),
        ),
        LibrarySession(openStorage: opener.call, log: NoopAppLog()),
        watchDebounce: const Duration(milliseconds: 20),
        dimensions: dimensions,
      );

      addTearDown(fakeStorage.dispose);
      addTearDown(sut.dispose);
    });

    test('Given rapid stored-row updates When the watch emits Then only the latest batch is applied', () async {
      await sut.open('/photos');

      final updates = <LibrarySnapshot>[];
      final subscription = sut.updates.listen((snapshot) {
        if (snapshot != null) updates.add(snapshot);
      });
      addTearDown(subscription.cancel);

      fakeStorage.emitRows([_stored('A_Dal_2019_Fatal_Error_2019-02-16.jpg', width: 900)]);
      fakeStorage.emitRows([_stored('A_Dal_2019_Fatal_Error_2019-02-16.jpg', width: 1000, faceCount: 4)]);
      await Future<void>.delayed(const Duration(milliseconds: 60));

      expect(updates, hasLength(1));
      expect(updates.single.images.single.width, 1000);
      expect(updates.single.images.single.faceCount, 4);
    });
  });

  group('load from disk', () {
    late Directory directory;
    late LibrarySession session;
    late LibraryRepositoryImpl sut;

    setUp(() {
      directory = Directory.systemTemp.createTempSync('phloreto_library_');
      File(
        fixtureImagePath('A_Dal_2019_Fatal_Error_2019-02-16.jpg'),
      ).copySync('${directory.path}/A_Dal_2019_Fatal_Error_2019-02-16.jpg');
      session = LibrarySession(log: NoopAppLog());
      sut = LibraryRepositoryImpl(ImageFolderSource(), session, dimensions: const ImageDimensionsReader());

      addTearDown(() async {
        await sut.dispose();
        await session.close();
        if (directory.existsSync()) directory.deleteSync(recursive: true);
      });
    });

    test('Given a folder on disk When the library is opened Then storage is opened and the scan is planned', () async {
      final result = await sut.open(directory.path);
      final snapshot = result.valueOrNull;

      expect(result.isOk, isTrue);
      expect(snapshot?.folderPath, directory.path);
      expect(snapshot?.imageCount, 1);
      expect(snapshot?.images.single.relativePath, 'A_Dal_2019_Fatal_Error_2019-02-16.jpg');
      expect(snapshot?.missingCount, 0);
      expect(sut.snapshot?.pendingScanPaths, ['A_Dal_2019_Fatal_Error_2019-02-16.jpg']);
      expect(snapshot?.images.single.width, 1920);
      expect(snapshot?.images.single.height, 1280);
    });

    test(
      'Given a pending image When a stored scan result arrives Then the snapshot shows the processed dimensions',
      () async {
        await sut.open(directory.path);
        final image = sut.snapshot!.images.single;
        expect(image.isProcessed, isFalse);

        final updated = sut.updates.firstWhere((snapshot) => snapshot?.images.single.isProcessed ?? false);
        final storage = await session.storageFor(directory.path);
        await storage.saveImageResult(
          relativePath: image.relativePath,
          width: 640,
          height: 480,
          sizeBytes: image.sizeBytes,
          mtimeMs: image.mtimeMs,
          detectedFaces: const [],
        );
        final snapshot = await updated.timeout(const Duration(seconds: 5));

        expect(snapshot?.images.single.width, 640);
        expect(snapshot?.images.single.height, 480);
        expect(snapshot?.images.single.isProcessed, isTrue);
      },
    );
  });
}

StoredImage _stored(
  String relativePath, {
  bool processed = true,
  int width = 800,
  int height = 600,
  int faceCount = 0,
  String? error,
}) {
  return StoredImage(
    id: relativePath.hashCode,
    relativePath: relativePath,
    width: width,
    height: height,
    sizeBytes: 100,
    mtimeMs: 1,
    lastSeenAt: 1,
    faceCount: faceCount,
    processedAt: processed ? 1 : null,
    error: error,
  );
}

ImageFile _file(String relativePath, {int sizeBytes = 100, int mtimeMs = 1}) {
  final separator = relativePath.lastIndexOf('/');
  return ImageFile(
    absolutePath: '/photos/$relativePath',
    relativePath: relativePath,
    name: separator < 0 ? relativePath : relativePath.substring(separator + 1),
    subdirectory: separator < 0 ? '' : relativePath.substring(0, separator),
    sizeBytes: sizeBytes,
    mtimeMs: mtimeMs,
  );
}
