import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/domain/domain.dart';

/// Loads one image and keeps its faces in sync with storage.
class ViewerBloc extends Bloc<ViewerEvent, ViewerState> {
  ViewerBloc({
    required this.relativePath,
    required this.scope,
    required GetImageDetails details,
    required ImageRepository images,
    required PeopleRepository people,
    required PreferencesRepository preferences,
  }) : _details = details,
       _images = images,
       _people = people,
       _preferences = preferences,
       super(ViewerState(relativePath: relativePath, detailsOpen: preferences.imageDetailsOpen)) {
    on<ViewerStarted>(_onStarted);
    on<ViewerRetryRequested>(_onRetry);
    on<ViewerFaceHighlighted>(_onFaceHighlighted);
    on<ViewerFaceUnhighlighted>(_onFaceUnhighlighted);
    on<ViewerSetAvatarRequested>(_onSetAvatar);
    on<ViewerActionErrorShown>(_onActionErrorShown);
    on<ViewerToggleDetails>(_onToggleDetails);
  }

  final String relativePath;
  final ViewerScope scope;
  final GetImageDetails _details;
  final ImageRepository _images;
  final PeopleRepository _people;
  final PreferencesRepository _preferences;

  Future<void> _onStarted(ViewerStarted event, Emitter<ViewerState> emit) => _load(emit);

  Future<void> _onRetry(ViewerRetryRequested event, Emitter<ViewerState> emit) => _load(emit);

  Future<void> _load(Emitter<ViewerState> emit) async {
    emit(
      ViewerState(
        relativePath: relativePath,
        loading: true,
        highlightedFaceId: state.highlightedFaceId,
        detailsOpen: state.detailsOpen,
      ),
    );
    final result = await _details(relativePath, scope: scope);
    if (isClosed) return;

    switch (result) {
      case Err():
        emit(state.copyWith(loading: false, failure: result.failure));
        return;
      case Ok():
        break;
    }
    final value = result.value;
    if (value == null) {
      emit(state.copyWith(loading: false, failure: ImageFailure(AppFailureReason.readImage)));
      return;
    }
    emit(
      state.copyWith(
        loading: false,
        image: value.image,
        faces: const [],
        facesLoading: true,
        previousPath: value.previousPath,
        nextPath: value.nextPath,
        clearFailure: true,
      ),
    );

    await emit.onEach(
      _images.watchFaces(relativePath),
      onData: (result) => result.fold(
        ok: (faces) => emit(state.copyWith(faces: faces, facesLoading: false, clearFacesFailure: true)),
        err: (failure) => emit(state.copyWith(facesFailure: failure, facesLoading: false)),
      ),
      onError: (Object error, StackTrace stackTrace) => emit(
        state.copyWith(
          facesFailure: ImageFailure(AppFailureReason.readFaces, cause: error, stackTrace: stackTrace),
          facesLoading: false,
        ),
      ),
    );
  }

  void _onFaceHighlighted(ViewerFaceHighlighted event, Emitter<ViewerState> emit) {
    if (state.highlightedFaceId == event.faceId) return;
    emit(state.copyWith(highlightedFaceId: event.faceId, clearHighlightedFace: event.faceId == null));
  }

  void _onFaceUnhighlighted(ViewerFaceUnhighlighted event, Emitter<ViewerState> emit) {
    if (state.highlightedFaceId != event.faceId) return;
    emit(state.copyWith(clearHighlightedFace: true));
  }

  Future<void> _onSetAvatar(ViewerSetAvatarRequested event, Emitter<ViewerState> emit) async {
    final face = state.faces.where((face) => face.id == event.faceId).firstOrNull;
    final person = face?.person;
    if (face == null || person == null) return;

    final result = await _people.setAvatar(person.id, face.id);
    if (isClosed) return;
    result.onError((failure) => emit(state.copyWith(actionFailure: failure)));
  }

  void _onActionErrorShown(ViewerActionErrorShown event, Emitter<ViewerState> emit) {
    if (state.actionFailure == null) return;
    emit(state.copyWith(clearActionFailure: true));
  }

  void _onToggleDetails(ViewerToggleDetails event, Emitter<ViewerState> emit) {
    final updatedState = state.copyWith(detailsOpen: !state.detailsOpen);
    emit(updatedState);
    _preferences.imageDetailsOpen = updatedState.detailsOpen;
    if (!updatedState.detailsOpen) {
      add(const ViewerFaceHighlighted(null));
    }
  }
}

sealed class ViewerEvent {
  const ViewerEvent();
}

final class ViewerStarted extends ViewerEvent {
  const ViewerStarted();
}

final class ViewerRetryRequested extends ViewerEvent {
  const ViewerRetryRequested();
}

/// Highlights [faceId], or clears all highlighting when [faceId] is null.
final class ViewerFaceHighlighted extends ViewerEvent {
  const ViewerFaceHighlighted(this.faceId);

  final int? faceId;
}

/// Clears the highlight only if [faceId] still owns it.
///
/// Focus and hover leave events can be delivered after another face has already claimed the highlight.
/// This allow the bloc to prevent that overwriting.
final class ViewerFaceUnhighlighted extends ViewerEvent {
  const ViewerFaceUnhighlighted(this.faceId);

  final int faceId;
}

final class ViewerSetAvatarRequested extends ViewerEvent {
  const ViewerSetAvatarRequested(this.faceId);

  final int faceId;
}

final class ViewerActionErrorShown extends ViewerEvent {
  const ViewerActionErrorShown();
}

final class ViewerToggleDetails extends ViewerEvent {
  const ViewerToggleDetails();
}

class ViewerState {
  const ViewerState({
    required this.relativePath,
    required this.detailsOpen,
    this.image,
    this.faces = const [],
    this.loading = true,
    this.failure,
    this.facesLoading = false,
    this.facesFailure,
    this.highlightedFaceId,
    this.previousPath,
    this.nextPath,
    this.actionFailure,
  });

  final String relativePath;
  final LibraryImage? image;
  final List<FaceDetails> faces;
  final bool loading;
  final AppFailure? failure;
  final bool facesLoading;
  final AppFailure? facesFailure;
  final int? highlightedFaceId;
  final String? previousPath;
  final String? nextPath;
  final AppFailure? actionFailure;
  final bool detailsOpen;

  ViewerState copyWith({
    LibraryImage? image,
    List<FaceDetails>? faces,
    bool? loading,
    AppFailure? failure,
    bool? facesLoading,
    AppFailure? facesFailure,
    int? highlightedFaceId,
    String? previousPath,
    String? nextPath,
    AppFailure? actionFailure,
    bool clearFailure = false,
    bool clearFacesFailure = false,
    bool clearHighlightedFace = false,
    bool clearActionFailure = false,
    bool? detailsOpen,
  }) {
    return ViewerState(
      relativePath: relativePath,
      image: image ?? this.image,
      faces: faces ?? this.faces,
      loading: loading ?? this.loading,
      failure: clearFailure ? null : (failure ?? this.failure),
      facesLoading: facesLoading ?? this.facesLoading,
      facesFailure: clearFacesFailure ? null : (facesFailure ?? this.facesFailure),
      highlightedFaceId: clearHighlightedFace ? null : (highlightedFaceId ?? this.highlightedFaceId),
      previousPath: previousPath ?? this.previousPath,
      nextPath: nextPath ?? this.nextPath,
      actionFailure: clearActionFailure ? null : (actionFailure ?? this.actionFailure),
      detailsOpen: detailsOpen ?? this.detailsOpen,
    );
  }
}
