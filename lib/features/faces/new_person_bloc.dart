import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:stream_transform/stream_transform.dart';

/// Loads one face and creates a named, pinned person from it.
class NewPersonBloc extends Bloc<NewPersonEvent, NewPersonState> {

  NewPersonBloc({
    required this.relativePath,
    required this.faceId,
    required PeopleRepository people,
    required ImageRepository images,
    required GetImageDetails details,
    NewPersonState initialState = const NewPersonState(),
  }) : _people = people,
       _images = images,
       _details = details,
       super(initialState) {
    on<NewPersonStarted>(_onStarted);
    on<NewPersonRetryRequested>(_onRetry);
    on<NewPersonNameChanged>(_onNameChanged);
    on<NewPersonCreateRequested>(_onCreate);
  }

  final String relativePath;
  final int faceId;
  final PeopleRepository _people;
  final ImageRepository _images;
  final GetImageDetails _details;

  final StreamController<void> _reload = StreamController<void>.broadcast();
  bool _watching = false;

  Future<void> _onStarted(NewPersonStarted event, Emitter<NewPersonState> emit) async {
    if (_watching) return;

    emit(state.copyWith(loading: true, clearLoadFailure: true));

    final details = await _details(relativePath, scope: const LibraryScope());
    if (isClosed) return;
    switch (details) {
      case Err(:final failure):
        emit(state.copyWith(loading: false, loadFailure: failure));
        return;
      case Ok(value: null):
        emit(
          state.copyWith(loading: false, loadFailure: const NotFoundFailure(AppFailureReason.imageNoLongerInLibrary)),
        );
        return;
      case Ok(value: final image?):
        emit(state.copyWith(image: image.image));
    }

    _watching = true;
    await emit.forEach(
      _reload.stream.startWith(null).switchMap((_) => _images.watchFaces(relativePath)),
      onData: _stateFrom,
      onError: (Object error, StackTrace stackTrace) => state.copyWith(
        loading: false,
        loadFailure: ImageFailure(AppFailureReason.readFaces, cause: error, stackTrace: stackTrace),
      ),
    );
  }

  NewPersonState _stateFrom(AppResult<List<FaceDetails>> result) {
    final (:faces, :failure) = result.fold(
      ok: (faces) => (faces: faces, failure: null),
      err: (failure) => (faces: const <FaceDetails>[], failure: failure),
    );
    if (failure != null) {
      return state.copyWith(loading: false, loadFailure: failure);
    }

    FaceDetails? face;
    for (final candidate in faces) {
      if (candidate.id == faceId) {
        face = candidate;
        break;
      }
    }
    if (face == null) {
      return state.copyWith(loading: false, loadFailure: const NotFoundFailure(AppFailureReason.faceNoLongerExists));
    }

    return state.copyWith(loading: false, face: face, clearLoadFailure: true);
  }

  Future<void> _onRetry(NewPersonRetryRequested event, Emitter<NewPersonState> emit) async {
    if (state.image == null) {
      await _onStarted(const NewPersonStarted(), emit);
      return;
    }
    emit(state.copyWith(loading: true, clearLoadFailure: true));
    _reload.add(null);
  }

  void _onNameChanged(NewPersonNameChanged event, Emitter<NewPersonState> emit) {
    emit(state.copyWith(name: event.name, clearSubmitFailure: true));
  }

  Future<void> _onCreate(NewPersonCreateRequested event, Emitter<NewPersonState> emit) async {
    if (!state.canCreate) return;

    final name = state.name.trim();
    emit(state.copyWith(submitting: true, clearSubmitFailure: true));

    final result = await _people.createPersonForFace(faceId: faceId, name: name);
    if (isClosed) return;

    result.fold(
      ok: (person) => emit(state.copyWith(submitting: false, created: person)),
      err: (failure) => emit(state.copyWith(submitting: false, submitFailure: failure)),
    );
  }

  @override
  Future<void> close() async {
    await _reload.close();
    return super.close();
  }
}

sealed class NewPersonEvent {
  const NewPersonEvent();
}

final class NewPersonStarted extends NewPersonEvent {
  const NewPersonStarted();
}

final class NewPersonRetryRequested extends NewPersonEvent {
  const NewPersonRetryRequested();
}

final class NewPersonNameChanged extends NewPersonEvent {
  const NewPersonNameChanged(this.name);

  final String name;
}

final class NewPersonCreateRequested extends NewPersonEvent {
  const NewPersonCreateRequested();
}

class NewPersonState {
  const NewPersonState({
    this.loading = true,
    this.face,
    this.image,
    this.name = '',
    this.submitting = false,
    this.loadFailure,
    this.submitFailure,
    this.created,
  });

  final bool loading;
  final FaceDetails? face;
  final LibraryImage? image;
  final String name;
  final bool submitting;
  final AppFailure? loadFailure;
  final AppFailure? submitFailure;
  final PersonSummary? created;

  bool get canCreate =>
      face != null && image != null && name.trim().isNotEmpty && !submitting && !loading && loadFailure == null;

  NewPersonState copyWith({
    bool? loading,
    FaceDetails? face,
    LibraryImage? image,
    String? name,
    bool? submitting,
    AppFailure? loadFailure,
    bool clearLoadFailure = false,
    AppFailure? submitFailure,
    bool clearSubmitFailure = false,
    PersonSummary? created,
  }) {
    return NewPersonState(
      loading: loading ?? this.loading,
      face: face ?? this.face,
      image: image ?? this.image,
      name: name ?? this.name,
      submitting: submitting ?? this.submitting,
      loadFailure: clearLoadFailure ? null : (loadFailure ?? this.loadFailure),
      submitFailure: clearSubmitFailure ? null : (submitFailure ?? this.submitFailure),
      created: created ?? this.created,
    );
  }
}
