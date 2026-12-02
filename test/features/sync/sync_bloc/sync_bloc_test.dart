import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/sync/sync_bloc/sync_bloc.dart';

import '../../../support/library_fakes.dart';
import '../../../support/photos_fixtures.dart';
import '../../../support/sync_fakes.dart';

void main() {
  late FakeSettingsRepository settings;
  late FakeScanService scan;
  late FakeLibraryRepository library;
  late SyncBloc sut;

  Future<void> start() async {
    final loaded = sut.stream.firstWhere((state) => !state.loading);
    sut.add(const SyncStarted());
    await loaded;
    await pumpEventQueue();
  }

  setUp(() {
    settings = FakeSettingsRepository();
    scan = FakeScanService();
    library = FakeLibraryRepository(snapshot: photosSnapshot);
    sut = SyncBloc(library, settings, scan);
  });

  tearDown(() async {
    await sut.close();
    await scan.dispose();
    await library.dispose();
  });

  group('start', () {
    test('Given default settings When started Then the config and stats are loaded', () async {
      await start();

      expect(sut.state.snapshot, photosSnapshot);
      expect(sut.state.config, RecognitionConfig.defaults);
      expect(sut.state.draft, RecognitionConfig.defaults);
      expect(sut.state.storage?.faceCount, 12);
      expect(sut.state.storage?.namedPersonCount, 2);
      expect(sut.state.isDirty, isFalse);
      expect(sut.state.loading, isFalse);
    });

    test('Given a stats failure When started Then the failure is stored', () async {
      settings.statsFailure = SettingsFailure(AppFailureReason.readStats);

      await start();

      expect(sut.state.failure, isA<SettingsFailure>());
      expect((sut.state.failure! as SettingsFailure).reason, AppFailureReason.readStats);
      expect(sut.state.storage, isNull);
    });
  });

  group('loaded sync', () {
    setUp(start);

    group('config changed', () {
      test('Given a loaded sync When a grouping setting changes Then only the grouping draft is dirty', () async {
        sut.add(const SyncConfigChanged(maxDistance: 0.6));
        await sut.stream.firstWhere((state) => state.isDirty);

        expect(sut.state.draft, RecognitionConfig.defaults.copyWith(maxDistance: 0.6));
        expect(sut.state.clusterDirty, isTrue);
        expect(sut.state.detectionDirty, isFalse);
      });

      test('Given a loaded sync When a detection setting changes Then only the detection draft is dirty', () async {
        sut.add(const SyncConfigChanged(minScore: 0.8));
        await sut.stream.firstWhere((state) => state.detectionDirty);

        expect(sut.state.draft, RecognitionConfig.defaults.copyWith(minScore: 0.8));
        expect(sut.state.detectionDirty, isTrue);
        expect(sut.state.clusterDirty, isFalse);
      });
    });

    group('config applied', () {
      test('Given a grouping change When applied Then it reclusters without starting a scan', () async {
        settings.applyChange = SettingsChange.cluster;
        sut.add(const SyncConfigChanged(minFaces: 5));
        await sut.stream.firstWhere((state) => state.isDirty);

        sut.add(const SyncConfigApplied());
        await sut.stream.firstWhere((state) => !state.applying && state.config.minFaces == 5);

        expect(settings.applyCalls, 1);
        expect(settings.reclusterCalls, 1);
        expect(scan.startCalls, 0);
        expect(sut.state.notice, SyncNotice.groupingSettingsApplied);
      });

      test('Given a detection change When applied Then it resets faces and starts a scan', () async {
        settings.applyChange = SettingsChange.detection;
        sut.add(const SyncConfigChanged(minScore: 0.8));
        await sut.stream.firstWhere((state) => state.isDirty);

        sut.add(const SyncConfigApplied());
        await sut.stream.firstWhere((state) => !state.applying && state.config.minScore == 0.8);

        expect(settings.applyCalls, 1);
        expect(settings.resetCalls, 1);
        expect(scan.startCalls, 1);
        expect(settings.reclusterCalls, 0);
        expect(sut.state.notice, SyncNotice.detectionSettingsApplied);
      });

      test('Given a failing settings update When applied Then the draft is kept', () async {
        settings.applyFailure = SettingsFailure(AppFailureReason.updateSettings);
        sut.add(const SyncConfigChanged(minScore: 0.8));
        await sut.stream.firstWhere((state) => state.isDirty);

        sut.add(const SyncConfigApplied());
        await sut.stream.firstWhere((state) => !state.applying && state.failure != null);

        expect(sut.state.failure, isA<SettingsFailure>());
        expect((sut.state.failure! as SettingsFailure).reason, AppFailureReason.updateSettings);
        expect(sut.state.isDirty, isTrue);
        expect(scan.startCalls, 0);
      });
    });

    group('index invalidation', () {
      test('Given a loaded sync When the vector index is invalidated Then stats are refreshed', () async {
        sut.add(const SyncIndexInvalidationRequested());
        await sut.stream.firstWhere((state) => !state.invalidatingIndex && state.storage?.indexBytes == 0);

        expect(settings.invalidateCalls, 1);
        expect(sut.state.notice, SyncNotice.vectorIndexCleared);
      });
    });

    group('delete', () {
      test('Given a loaded sync When delete is requested Then it asks for confirmation first', () async {
        sut.add(const SyncDeleteRequested());
        await sut.stream.firstWhere((state) => state.confirmDelete);

        expect(settings.deleteCalls, 0);
        expect(sut.state.confirmDelete, isTrue);
      });

      test('Given a confirmed delete When confirmed Then the scan stops and the database is deleted', () async {
        sut.add(const SyncDeleteRequested());
        await sut.stream.firstWhere((state) => state.confirmDelete);

        sut.add(const SyncDeleteConfirmed());
        await sut.stream.firstWhere((state) => !state.deleting && state.notice != null);

        expect(settings.deleteCalls, 1);
        expect(scan.cancelCalls, 1);
        expect(sut.state.storage?.faceCount, 0);
        expect(sut.state.databaseDeleted, isTrue);
        expect(sut.state.notice, SyncNotice.databaseDeleted);
      });

      test('Given a delete failure When confirmed Then the library is kept', () async {
        settings.deleteFailure = SettingsFailure(AppFailureReason.deleteDatabase);
        sut.add(const SyncDeleteRequested());
        await sut.stream.firstWhere((state) => state.confirmDelete);

        sut.add(const SyncDeleteConfirmed());
        await sut.stream.firstWhere((state) => !state.deleting && state.failure != null);

        expect(sut.state.failure, isA<SettingsFailure>());
        expect((sut.state.failure! as SettingsFailure).reason, AppFailureReason.deleteDatabase);
        expect(sut.state.snapshot, isNotNull);
        expect(sut.state.storage?.faceCount, 12);
      });
    });

    group('close folder', () {
      test('Given a loaded sync When the folder closes Then the scan stops first and the library closes', () async {
        sut.add(const SyncCloseFolderRequested());
        await sut.stream.firstWhere((state) => state.snapshot == null);

        expect(scan.cancelCalls, 1);
        expect(library.snapshot, isNull);
      });
    });

    group('apply failures', () {
      test('Given a detection reset failure When applied Then the failure is stored', () async {
        settings
          ..applyChange = SettingsChange.detection
          ..resetFailure = SettingsFailure(AppFailureReason.resetFaceData);
        sut.add(const SyncConfigChanged(minScore: 0.8));
        await sut.stream.firstWhere((state) => state.isDirty);

        sut.add(const SyncConfigApplied());
        await sut.stream.firstWhere((state) => !state.applying && state.failure != null);

        expect(settings.resetCalls, 1);
        expect(scan.startCalls, 0);
        expect(sut.state.failure, isA<SettingsFailure>());
        expect((sut.state.failure! as SettingsFailure).reason, AppFailureReason.resetFaceData);
      });

      test('Given a scan start failure When a detection change is applied Then the failure is stored', () async {
        settings.applyChange = SettingsChange.detection;
        scan.startFailure = ScanFailure(AppFailureReason.couldNotStartScan);
        sut.add(const SyncConfigChanged(minScore: 0.8));
        await sut.stream.firstWhere((state) => state.isDirty);

        sut.add(const SyncConfigApplied());
        await sut.stream.firstWhere((state) => !state.applying && state.failure != null);

        expect(scan.startCalls, 1);
        expect(library.refreshCalls, 1);
        expect(sut.state.failure, isA<AppFailure>());
        expect(sut.state.failure!.reason, AppFailureReason.couldNotStartScan);
      });

      test('Given a recluster failure When a grouping change is applied Then the failure is stored', () async {
        settings
          ..applyChange = SettingsChange.cluster
          ..reclusterFailure = SettingsFailure(AppFailureReason.recluster);
        sut.add(const SyncConfigChanged(minFaces: 5));
        await sut.stream.firstWhere((state) => state.isDirty);

        sut.add(const SyncConfigApplied());
        await sut.stream.firstWhere((state) => !state.applying && state.failure != null);

        expect(settings.reclusterCalls, 1);
        expect(scan.startCalls, 0);
        expect(sut.state.failure, isA<SettingsFailure>());
        expect((sut.state.failure! as SettingsFailure).reason, AppFailureReason.recluster);
      });
    });

    group('invalidation failure', () {
      test('Given an index failure When invalidated Then the failure is stored', () async {
        settings.invalidateFailure = SettingsFailure(AppFailureReason.invalidateIndex);

        sut.add(const SyncIndexInvalidationRequested());
        await sut.stream.firstWhere((state) => !state.invalidatingIndex && state.failure != null);

        expect(settings.invalidateCalls, 1);
        expect(sut.state.failure, isA<SettingsFailure>());
        expect((sut.state.failure! as SettingsFailure).reason, AppFailureReason.invalidateIndex);
      });
    });

    group('stop scan failures', () {
      test('Given a scan stop failure When deleting Then the failure is stored and the database is kept', () async {
        scan.cancelAndWaitError = StateError('stop failed');
        sut.add(const SyncDeleteRequested());
        await sut.stream.firstWhere((state) => state.confirmDelete);

        sut.add(const SyncDeleteConfirmed());
        await sut.stream.firstWhere((state) => !state.deleting && state.failure != null);

        expect(settings.deleteCalls, 0);
        expect(sut.state.failure, isA<ScanFailure>());
        expect((sut.state.failure! as ScanFailure).reason, AppFailureReason.couldNotStopSyncBeforeDelete);
      });

      test(
        'Given a scan stop failure When closing the folder Then the failure is stored and the library stays open',
        () async {
          scan.cancelAndWaitError = StateError('stop failed');

          sut.add(const SyncCloseFolderRequested());
          await sut.stream.firstWhere((state) => !state.closing && state.failure != null);

          expect(library.closeCalls, 0);
          expect(sut.state.failure, isA<ScanFailure>());
          expect((sut.state.failure! as ScanFailure).reason, AppFailureReason.couldNotStopSyncBeforeClose);
        },
      );
    });

    group('close failures', () {
      test('Given a library close failure When closing the folder Then the failure is stored', () async {
        library.closeResult = Err(StorageFailure(AppFailureReason.couldNotCloseLibrary));

        sut.add(const SyncCloseFolderRequested());
        await sut.stream.firstWhere((state) => !state.closing && state.failure != null);

        expect(library.closeCalls, 1);
        expect(sut.state.failure, isA<StorageFailure>());
        expect((sut.state.failure! as StorageFailure).reason, AppFailureReason.couldNotCloseLibrary);
      });
    });

    group('scan updates', () {
      test('Given a running scan When it starts Then syncing is true', () async {
        scan.emit(const ScanProgress(phase: ScanPhase.running, total: 10, processed: 5));

        await sut.stream.firstWhere((state) => state.syncing);

        expect(sut.state.syncing, isTrue);
      });

      test('Given a running scan When it completes Then stats are refreshed and syncing is false', () async {
        settings.storage = const StorageSummary(
          faceCount: 99,
          personCount: 4,
          namedPersonCount: 2,
          databaseBytes: 2048,
          walBytes: 0,
          indexBytes: 0,
        );

        scan.emit(const ScanProgress(phase: ScanPhase.running, total: 10, processed: 5));
        await sut.stream.firstWhere((state) => state.syncing);

        scan.emit(const ScanProgress(phase: ScanPhase.completed, total: 10, processed: 10));
        await sut.stream.firstWhere((state) => !state.syncing);

        expect(sut.state.storage?.faceCount, 99);
      });
    });

    group('snapshot updates', () {
      test('Given a loaded sync When the snapshot clears Then the sync state clears', () async {
        library.emit(null);
        await pumpEventQueue();

        expect(sut.state.snapshot, isNull);
        expect(sut.state.storage, isNull);
      });
    });
  });
}
