import 'package:phloreto/domain/domain.dart';

sealed class SyncEvent {
  const SyncEvent();
}

final class SyncStarted extends SyncEvent {
  const SyncStarted();
}

final class SyncRetryRequested extends SyncEvent {
  const SyncRetryRequested();
}

final class SyncConfigChanged extends SyncEvent {
  const SyncConfigChanged({this.minScore, this.nmsThreshold, this.maxDistance, this.minFaces});

  final double? minScore;
  final double? nmsThreshold;
  final double? maxDistance;
  final int? minFaces;
}

final class SyncConfigDiscarded extends SyncEvent {
  const SyncConfigDiscarded();
}

final class SyncConfigApplied extends SyncEvent {
  const SyncConfigApplied();
}

final class SyncIndexInvalidationRequested extends SyncEvent {
  const SyncIndexInvalidationRequested();
}

final class SyncDeleteRequested extends SyncEvent {
  const SyncDeleteRequested();
}

final class SyncDeleteCancelled extends SyncEvent {
  const SyncDeleteCancelled();
}

final class SyncDeleteConfirmed extends SyncEvent {
  const SyncDeleteConfirmed();
}

final class SyncCloseFolderRequested extends SyncEvent {
  const SyncCloseFolderRequested();
}

final class SnapshotChanged extends SyncEvent {
  const SnapshotChanged(this.snapshot);

  final LibrarySnapshot? snapshot;
}

final class StatsRefreshRequested extends SyncEvent {
  const StatsRefreshRequested();
}
