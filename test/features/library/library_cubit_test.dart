import 'dart:async';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/library/library_cubit.dart';

import '../../support/library_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeLibraryRepository repository;
  late FakeFolderPicker picker;
  late LibraryCubit sut;

  setUp(() {
    repository = FakeLibraryRepository(snapshot: _sampleSnapshot);
    picker = FakeFolderPicker();
    sut = LibraryCubit(repository, picker);
  });

  tearDown(() async {
    await sut.close();
    await repository.dispose();
  });

  group('open', () {
    test('Given an openable folder When opened Then it moves through loading to ready', () async {
      final states = <LibraryStatus>[];
      final subscription = sut.stream.listen((state) => states.add(state.status));
      addTearDown(subscription.cancel);

      await sut.open('/photos');
      await pumpEventQueue();

      expect(repository.lastOpenPath, '/photos');
      expect(sut.state.status, LibraryStatus.ready);
      expect(sut.state.snapshot, _sampleSnapshot);
      expect(states, [LibraryStatus.loading, LibraryStatus.ready]);
    });

    test('Given open progress When opened Then it is forwarded and cleared on ready', () async {
      repository.openProgress = const [
        LibraryOpenProgress(phase: LibraryOpenPhase.scanningFolder),
        LibraryOpenProgress(phase: LibraryOpenPhase.openingLibrary, imagesFound: 1),
        LibraryOpenProgress(
          phase: LibraryOpenPhase.readingImageSizes,
          imagesFound: 1,
          waitingToScan: 1,
          completed: 0,
          total: 1,
        ),
      ];
      final states = <LibraryState>[];
      final subscription = sut.stream.listen(states.add);
      addTearDown(subscription.cancel);

      await sut.open('/photos');
      await pumpEventQueue();

      final progress = [
        for (final state in states)
          if (state.openProgress != null) state.openProgress!,
      ];
      expect(
        [for (final step in progress) step.phase],
        [LibraryOpenPhase.scanningFolder, LibraryOpenPhase.openingLibrary, LibraryOpenPhase.readingImageSizes],
      );
      expect(sut.state.status, LibraryStatus.ready);
      expect(sut.state.openProgress, isNull);
    });

    test('Given an open failure When opened Then the failure and pending path are kept', () async {
      repository.openResult = const Err(FolderFailure(AppFailureReason.couldNotReadFolder));

      await sut.open('/missing');

      expect(sut.state.status, LibraryStatus.failure);
      expect(sut.state.failure, isA<FolderFailure>());
      expect((sut.state.failure! as FolderFailure).reason, AppFailureReason.couldNotReadFolder);
      expect(sut.state.pendingPath, '/missing');
    });
  });

  group('refresh', () {
    test('Given an open library When refreshed successfully Then the new snapshot is emitted', () async {
      await sut.open('/photos');
      final updated = _sampleSnapshot.copyWith(missingCount: 0);
      repository.refreshResult = Ok(updated);

      await sut.refresh();

      expect(repository.refreshCalls, 1);
      expect(sut.state.status, LibraryStatus.ready);
      expect(sut.state.snapshot, updated);
    });

    test('Given a refresh failure When refreshed Then the snapshot is kept', () async {
      await sut.open('/photos');
      repository.refreshResult = const Err(StorageFailure(AppFailureReason.couldNotPrepareLibrary));

      await sut.refresh();

      expect(repository.refreshCalls, 1);
      expect(sut.state.status, LibraryStatus.failure);
      expect(sut.state.snapshot, _sampleSnapshot);
    });
  });

  group('pick', () {
    test('Given a chosen folder When picked Then the folder is opened', () async {
      picker.nextPath = '/photos';

      await sut.pick();

      expect(picker.calls, 1);
      expect(repository.openCalls, 1);
      expect(repository.lastOpenPath, '/photos');
      expect(sut.state.status, LibraryStatus.ready);
      expect(sut.state.snapshot, _sampleSnapshot);
    });

    test('Given a cancelled picker When picked Then the state returns to initial', () async {
      await sut.pick();

      expect(sut.state.status, LibraryStatus.initial);
      expect(repository.openCalls, 0);
    });

    test('Given a throwing picker When picked Then the picker failure is stored without a pending path', () async {
      picker.error = StateError('no picker');

      await sut.pick();

      expect(sut.state.status, LibraryStatus.failure);
      expect(sut.state.failure, isA<PlatformFailure>());
      expect((sut.state.failure! as PlatformFailure).reason, AppFailureReason.folderPickerFailed);
      expect(sut.state.pendingPath, isNull);
      expect(sut.state.canRetry, isFalse);
    });
  });

  group('retry', () {
    test('Given a failed folder When retried Then the pending path is reopened without the picker', () async {
      picker.nextPath = '/broken';
      repository.openResult = const Err(FolderFailure(AppFailureReason.couldNotReadFolder));
      await sut.pick();
      expect(sut.state.canRetry, isTrue);

      repository.openResult = Ok(_sampleSnapshot);
      await sut.retry();

      expect(picker.calls, 1);
      expect(repository.openCalls, 2);
      expect(sut.state.status, LibraryStatus.ready);
      expect(sut.state.snapshot, _sampleSnapshot);
      expect(sut.state.pendingPath, isNull);
    });

    test('Given no pending path When retried Then a new pick starts', () async {
      await sut.retry();

      expect(picker.calls, 1);
      expect(sut.state.status, LibraryStatus.initial);
    });
  });

  group('close library', () {
    test('Given an open library When closed Then the state returns to initial', () async {
      await sut.open('/photos');

      await sut.closeLibrary();

      expect(repository.closeCalls, 1);
      expect(sut.state.status, LibraryStatus.initial);
      expect(sut.state.snapshot, isNull);
    });

    test('Given a pending cached image When the library closes Then image caches are cleared', () async {
      final key = Object();
      imageCache.putIfAbsent(key, () => OneFrameImageStreamCompleter(Completer<ImageInfo>().future));
      expect(imageCache.containsKey(key), isTrue);

      await sut.open('/photos');
      await sut.closeLibrary();

      expect(imageCache.containsKey(key), isFalse);
    });
  });

  group('updates', () {
    test(
      'Given a repository snapshot update When emitted Then the cubit becomes ready with the new snapshot',
      () async {
        await sut.open('/photos');
        final updated = _sampleSnapshot.copyWith(missingCount: 0);

        repository.emit(updated);
        await pumpEventQueue();

        expect(sut.state.status, LibraryStatus.ready);
        expect(sut.state.snapshot, updated);
      },
    );
  });
}

const _sampleSnapshot = LibrarySnapshot(
  folderPath: '/photos',
  images: [
    LibraryImage(
      relativePath: 'DCIM/A_Dal_2019_Fatal_Error_2019-02-16.jpg',
      name: 'A_Dal_2019_Fatal_Error_2019-02-16.jpg',
      subdirectory: 'DCIM',
      sizeBytes: 100,
      mtimeMs: 1,
      width: 1200,
      height: 800,
      faceCount: 2,
      outcome: ImageProcessed(),
    ),
    LibraryImage(relativePath: 'DCIM/b.jpg', name: 'b.jpg', subdirectory: 'DCIM', sizeBytes: 200, mtimeMs: 2),
  ],
  unreadableDirectories: [],
  missingCount: 4,
  pendingScanPaths: ['DCIM/b.jpg'],
);
