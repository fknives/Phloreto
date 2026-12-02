import 'package:phloreto/domain/domain.dart';

/// The folder itself could not be read (missing, permission denied, ...).
class FolderReadException implements Exception {
  const FolderReadException(this.path, this.reason);

  final String path;
  final AppFailureReason reason;

  @override
  String toString() => 'FolderReadException($path, $reason)';
}
