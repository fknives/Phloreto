import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/sync/scan_bloc.dart';

import '../../support/sync_fakes.dart';

void main() {
  late FakeScanService scanService;
  late ScanBloc sut;

  setUp(() {
    scanService = FakeScanService();
    sut = ScanBloc(scanService);
  });

  tearDown(() async {
    await sut.close();
    await scanService.dispose();
  });

  group('watching', () {
    setUp(() async {
      sut.add(const ScanWatchStarted());
      await pumpEventQueue();
    });

    group('start requested', () {
      test('Given a watched scan When a scan starts Then start is called and its progress is applied', () async {
        scanService.startProgress = const ScanProgress(phase: ScanPhase.running, total: 2, processed: 1, faces: 2);

        sut.add(const StartScanRequested());
        await pumpEventQueue();

        expect(scanService.startCalls, 1);
        expect(sut.state.progress.phase, ScanPhase.running);
        expect(sut.state.progress.processed, 1);
      });
    });

    test('Given a watched scan When start fails Then the failed phase is stored', () async {
      scanService.startFailure = ScanFailure(AppFailureReason.couldNotStartScan);

      sut.add(const StartScanRequested());
      await pumpEventQueue();

      expect(scanService.startCalls, 1);
      expect(sut.state.progress.phase, ScanPhase.failed);
      expect(sut.state.progress.error, AppFailureReason.couldNotStartScan);
      expect(sut.state.finishedAt, isNotNull);
    });

    group('progress updates', () {
      test('Given a watched scan When progress arrives Then the state follows it', () async {
        scanService.emit(
          const ScanProgress(
            phase: ScanPhase.running,
            total: 2,
            processed: 2,
            faces: 5,
            currentFile: 'b.jpg',
            elapsed: Duration(seconds: 2),
          ),
        );
        await pumpEventQueue();

        expect(sut.state.progress.phase, ScanPhase.running);
        expect(sut.state.progress.processed, 2);
        expect(sut.state.progress.faces, 5);
      });

      test('Given a running scan When it completes Then it is no longer running', () async {
        scanService.emit(
          const ScanProgress(
            phase: ScanPhase.completed,
            total: 2,
            processed: 2,
            faces: 5,
            elapsed: Duration(seconds: 2),
          ),
        );
        await pumpEventQueue();

        expect(sut.state.progress.phase, ScanPhase.completed);
        expect(sut.state.isRunning, isFalse);
        expect(sut.state.finishedAt, isNotNull);
      });
    });

    group('cancel requested', () {
      test('Given a running scan When cancel is requested Then it stops and asks the service', () async {
        sut.add(const StartScanRequested());
        await pumpEventQueue();
        sut.add(const CancelScanRequested());
        await pumpEventQueue();

        expect(scanService.cancelCalls, 1);
        expect(sut.state.progress.phase, ScanPhase.stopping);
      });
    });
  });
}
