import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/domain/domain.dart';

enum PhotosSort { newest, oldest, name }

extension PhotosSortLabel on PhotosSort {
  String label(En l) => switch (this) {
    PhotosSort.newest => l.newestSort,
    PhotosSort.oldest => l.oldestSort,
    PhotosSort.name => l.nameSort,
  };

  List<LibraryImage> sortImages(Iterable<LibraryImage> images) {
    final sorted = images.toList();
    switch (this) {
      case PhotosSort.newest:
        sorted.sort((a, b) {
          final byTime = b.mtimeMs.compareTo(a.mtimeMs);
          return byTime != 0 ? byTime : _byName(a, b);
        });
        break;
      case PhotosSort.oldest:
        sorted.sort((a, b) {
          final byTime = a.mtimeMs.compareTo(b.mtimeMs);
          return byTime != 0 ? byTime : _byName(a, b);
        });
        break;
      case PhotosSort.name:
        sorted.sort(_byName);
        break;
    }
    return sorted;
  }

  static int _byName(LibraryImage a, LibraryImage b) {
    final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
    return byName != 0 ? byName : a.relativePath.compareTo(b.relativePath);
  }
}

class PhotosState {
  const PhotosState({required this.snapshot, required this.sort, required this.images});

  factory PhotosState.from(LibrarySnapshot? snapshot) {
    final sort = PhotosSort.newest;
    return PhotosState(
      snapshot: snapshot,
      sort: sort,
      images: snapshot == null ? const [] : sort.sortImages(snapshot.images),
    );
  }

  final LibrarySnapshot? snapshot;
  final PhotosSort sort;
  final List<LibraryImage> images;
}

sealed class PhotosEvent {
  const PhotosEvent();
}

final class PhotosStarted extends PhotosEvent {
  const PhotosStarted();
}

final class PhotosSortChanged extends PhotosEvent {
  const PhotosSortChanged(this.sort);

  final PhotosSort sort;
}

/// Derived photo state: the live repository snapshot plus the selected sort.
class PhotosBloc extends Bloc<PhotosEvent, PhotosState> {
  PhotosBloc(this._repository) : super(PhotosState.from(_repository.snapshot)) {
    on<PhotosStarted>(_onStarted);
    on<PhotosSortChanged>(_onSortChanged);
  }

  final LibraryRepository _repository;

  Future<void> _onStarted(PhotosStarted event, Emitter<PhotosState> emit) {
    return emit.onEach(_repository.updates, onData: (snapshot) => emit(_stateFor(snapshot)));
  }

  void _onSortChanged(PhotosSortChanged event, Emitter<PhotosState> emit) {
    emit(PhotosState(snapshot: state.snapshot, sort: event.sort, images: event.sort.sortImages(state.images)));
  }

  PhotosState _stateFor(LibrarySnapshot? snapshot) {
    if (snapshot == null) {
      return PhotosState(snapshot: null, sort: state.sort, images: const []);
    }

    final next = snapshot.images;
    if (_sameOrder(state.images, next)) {
      final byPath = {for (final image in next) image.relativePath: image};
      return PhotosState(
        snapshot: snapshot,
        sort: state.sort,
        images: [for (final image in state.images) byPath[image.relativePath] ?? image],
      );
    }

    return PhotosState(snapshot: snapshot, sort: state.sort, images: state.sort.sortImages(next));
  }

  static bool _sameOrder(List<LibraryImage> current, List<LibraryImage> next) {
    if (current.length != next.length) return false;
    final byPath = {for (final image in next) image.relativePath: image};
    for (final image in current) {
      final candidate = byPath[image.relativePath];
      if (candidate == null || candidate.name != image.name || candidate.mtimeMs != image.mtimeMs) return false;
    }
    return true;
  }
}
