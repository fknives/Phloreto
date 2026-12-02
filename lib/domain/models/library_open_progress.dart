/// The work completed so far while opening a folder.
enum LibraryOpenPhase { scanningFolder, openingLibrary, readingImageSizes }

/// Progress reported while a folder is being opened.
///
/// Counts are nullable because they only become known partway through the open.
class LibraryOpenProgress {
  const LibraryOpenProgress({required this.phase, this.imagesFound, this.waitingToScan, this.completed, this.total});

  final LibraryOpenPhase phase;
  final int? imagesFound;
  final int? waitingToScan;
  final int? completed;
  final int? total;

  LibraryOpenProgress copyWith({
    LibraryOpenPhase? phase,
    int? imagesFound,
    int? waitingToScan,
    int? completed,
    int? total,
  }) {
    return LibraryOpenProgress(
      phase: phase ?? this.phase,
      imagesFound: imagesFound ?? this.imagesFound,
      waitingToScan: waitingToScan ?? this.waitingToScan,
      completed: completed ?? this.completed,
      total: total ?? this.total,
    );
  }
}
