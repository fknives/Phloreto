import '../failures.dart';

enum ScanPhase { idle, planning, running, stopping, completed, cancelled, failed }

/// Progress of the current or most recent scan.
class ScanProgress {
  const ScanProgress({
    this.phase = ScanPhase.idle,
    this.total = 0,
    this.processed = 0,
    this.failed = 0,
    this.faces = 0,
    this.currentFile,
    this.elapsed = Duration.zero,
    this.error,
    this.warningFailures,
  });

  static const idle = ScanProgress();

  final ScanPhase phase;
  final int total;
  final int processed;
  final int failed;
  final int faces;
  final String? currentFile;
  final Duration elapsed;
  final AppFailureReason? error;

  /// Number of files that failed when a completed scan has a warning.
  final int? warningFailures;

  bool get isRunning => phase == ScanPhase.running || phase == ScanPhase.stopping;
  bool get isFinished =>
      phase == ScanPhase.completed ||
      phase == ScanPhase.cancelled ||
      phase == ScanPhase.failed ||
      phase == ScanPhase.idle;

  double get fraction {
    if (total <= 0) return 0;
    return (processed / total).clamp(0, 1);
  }

  ScanProgress copyWith({
    ScanPhase? phase,
    int? total,
    int? processed,
    int? failed,
    int? faces,
    String? currentFile,
    Duration? elapsed,
    AppFailureReason? error,
    int? warningFailures,
    bool clearError = false,
    bool clearWarning = false,
  }) {
    return ScanProgress(
      phase: phase ?? this.phase,
      total: total ?? this.total,
      processed: processed ?? this.processed,
      failed: failed ?? this.failed,
      faces: faces ?? this.faces,
      currentFile: currentFile ?? this.currentFile,
      elapsed: elapsed ?? this.elapsed,
      error: clearError ? null : (error ?? this.error),
      warningFailures: clearWarning ? null : (warningFailures ?? this.warningFailures),
    );
  }
}
