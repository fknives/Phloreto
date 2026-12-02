import '../models/library_open_progress.dart';
import '../models/library_snapshot.dart';
import '../result.dart';

typedef LibraryOpenProgressCallback = void Function(LibraryOpenProgress progress);

/// The live library snapshot, derived from the folder manifest and the stored image rows.
abstract interface class LibraryRepository {
  LibrarySnapshot? get snapshot;

  /// Emitted when the snapshot changes, including stored rows written by a scan or by people edits.
  /// Emits null when the library is closed.
  Stream<LibrarySnapshot?> get updates;

  Future<AppResult<LibrarySnapshot>> open(String folderPath, {LibraryOpenProgressCallback? onProgress});

  Future<AppResult<LibrarySnapshot>> refresh();

  Future<AppResult<void>> close();

  Future<void> dispose();
}
