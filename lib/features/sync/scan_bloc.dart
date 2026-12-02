import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/domain/domain.dart';

/// Presentation state for the scan job: the progress the use case reports.
///
/// The scan writes stored rows; the library snapshot updates through its own database watcher.
class ScanBloc extends Bloc<ScanEvent, ScanState> {
  ScanBloc(this._scan, {ScanState initialState = const ScanState()}) : super(initialState) {
    on<ScanWatchStarted>(_onWatchStarted);
    on<StartScanRequested>(_onStart);
    on<CancelScanRequested>(_onCancel);
  }

  final ScanService _scan;

  Future<void> _onWatchStarted(ScanWatchStarted event, Emitter<ScanState> emit) {
    return emit.onEach(_scan.updates, onData: (progress) => emit(_progressState(progress)));
  }

  Future<void> _onStart(StartScanRequested event, Emitter<ScanState> emit) async {
    if (state.isRunning) return;

    emit(
      state.copyWith(starting: true, progress: const ScanProgress(phase: ScanPhase.planning), clearFinishedAt: true),
    );

    final result = await _scan.start();
    if (isClosed) return;
    result.onError(
      (failure) => emit(
        state.copyWith(
          starting: false,
          progress: state.progress.copyWith(phase: ScanPhase.failed, error: failure.reason),
          finishedAt: DateTime.now(),
        ),
      ),
    );
  }

  Future<void> _onCancel(CancelScanRequested event, Emitter<ScanState> emit) async {
    if (!state.isRunning) return;

    emit(state.copyWith(progress: state.progress.copyWith(phase: ScanPhase.stopping)));
    await _scan.cancel();
  }

  ScanState _progressState(ScanProgress progress) {
    final finished = switch (progress.phase) {
      ScanPhase.completed || ScanPhase.cancelled || ScanPhase.failed => DateTime.now(),
      ScanPhase.idle || ScanPhase.planning || ScanPhase.running || ScanPhase.stopping => null,
    };
    return state.copyWith(starting: false, progress: progress, finishedAt: finished, clearFinishedAt: finished == null);
  }
}

class ScanState {
  const ScanState({this.progress = ScanProgress.idle, this.starting = false, this.finishedAt});

  final ScanProgress progress;
  final bool starting;

  /// When the last run reached a completed/cancelled/failed phase.
  final DateTime? finishedAt;

  bool get isRunning => progress.isRunning || starting;

  double get fraction => progress.fraction;

  ScanState copyWith({ScanProgress? progress, bool? starting, DateTime? finishedAt, bool clearFinishedAt = false}) {
    return ScanState(
      progress: progress ?? this.progress,
      starting: starting ?? this.starting,
      finishedAt: clearFinishedAt ? null : (finishedAt ?? this.finishedAt),
    );
  }
}

sealed class ScanEvent {
  const ScanEvent();
}

/// Starts listening to [ScanService.updates]. Add once when the bloc is created.
final class ScanWatchStarted extends ScanEvent {
  const ScanWatchStarted();
}

final class StartScanRequested extends ScanEvent {
  const StartScanRequested();
}

final class CancelScanRequested extends ScanEvent {
  const CancelScanRequested();
}
