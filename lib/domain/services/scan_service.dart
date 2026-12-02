import '../models/scan_progress.dart';
import '../result.dart';

/// Long-running scan capability for the open library.
///
/// Stateful by design: it owns the detector resource and the active run.
abstract interface class ScanService {
  /// Progress of the current or most recent scan.
  Stream<ScanProgress> get updates;

  /// Scans the stale images in the open library.
  Future<AppResult<void>> start();

  /// Requests cancellation of the current scan.
  Future<void> cancel();

  /// Requests cancellation and waits for the run to finish.
  Future<void> cancelAndWait();

  Future<void> dispose();
}
