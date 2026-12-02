import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:stream_transform/stream_transform.dart';

/// Loads one face and the people it can move to, and owns the reassign action.
class ReassignBloc extends Bloc<ReassignEvent, ReassignState> {
  ReassignBloc({
    required this.relativePath,
    required this.faceId,
    required PeopleRepository people,
    required ImageRepository images,
    required GetImageDetails details,
  }) : _people = people,
       _images = images,
       _details = details,
       super(const ReassignState()) {
    on<ReassignStarted>(_onStarted);
    on<ReassignRetryRequested>(_onRetry);
    on<ReassignQueryChanged>(_onQueryChanged);
    on<ReassignPersonSelected>(_onPersonSelected);
    on<ReassignConfirmationRequested>(_onConfirmationRequested);
    on<ReassignMessageDismissed>(_onMessageDismissed);
  }

  final String relativePath;
  final int faceId;
  final PeopleRepository _people;
  final ImageRepository _images;
  final GetImageDetails _details;

  final StreamController<void> _reload = StreamController<void>.broadcast();
  bool _watching = false;

  Future<void> _onStarted(ReassignStarted event, Emitter<ReassignState> emit) async {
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
      _reload.stream.startWith(null).switchMap((_) {
        return _images
            .watchFaces(relativePath)
            .combineLatest(_people.watch(), (faces, people) => (faces: faces, people: people));
      }),
      onData: _stateFrom,
      onError: (Object error, StackTrace stackTrace) => state.copyWith(
        loading: false,
        loadFailure: PeopleFailure(AppFailureReason.readPeople, cause: error, stackTrace: stackTrace),
      ),
    );
  }

  ReassignState _stateFrom(({AppResult<List<FaceDetails>> faces, AppResult<List<PersonSummary>> people}) data) {
    final (:faces, :people) = data;
    final faceResult = faces.fold(
      ok: (value) => (value: value, failure: null),
      err: (failure) => (value: const <FaceDetails>[], failure: failure),
    );
    final peopleResult = people.fold(
      ok: (value) => (value: value, failure: null),
      err: (failure) => (value: state.people, failure: failure),
    );

    final failure = faceResult.failure ?? peopleResult.failure;
    if (failure != null) {
      return state.copyWith(loading: false, loadFailure: failure);
    }

    FaceDetails? face;
    for (final candidate in faceResult.value) {
      if (candidate.id == faceId) {
        face = candidate;
        break;
      }
    }
    if (face == null) {
      return state.copyWith(loading: false, loadFailure: const NotFoundFailure(AppFailureReason.faceNoLongerExists));
    }

    return state.copyWith(loading: false, face: face, people: peopleResult.value, clearLoadFailure: true);
  }

  Future<void> _onRetry(ReassignRetryRequested event, Emitter<ReassignState> emit) async {
    if (state.image == null) {
      await _onStarted(const ReassignStarted(), emit);
      return;
    }
    emit(state.copyWith(loading: true, clearLoadFailure: true));
    _reload.add(null);
  }

  void _onQueryChanged(ReassignQueryChanged event, Emitter<ReassignState> emit) {
    emit(state.copyWith(query: event.query, clearActionFailure: true, clearAssignedTo: true));
  }

  void _onPersonSelected(ReassignPersonSelected event, Emitter<ReassignState> emit) {
    if (state.submitting) return;
    if (event.personId == state.face?.person?.id) return;
    if (!state.people.any((person) => person.id == event.personId)) return;

    final selected = state.selectedPersonId == event.personId ? null : event.personId;
    emit(
      state.copyWith(
        selectedPersonId: selected,
        clearSelectedPerson: selected == null,
        clearActionFailure: true,
        clearAssignedTo: true,
      ),
    );
  }

  Future<void> _onConfirmationRequested(ReassignConfirmationRequested event, Emitter<ReassignState> emit) async {
    final person = state.selectedPerson;
    if (person == null || state.submitting) return;

    emit(state.copyWith(submittingPersonId: person.id, clearActionFailure: true, clearAssignedTo: true));

    final result = await _people.assignFace(faceId: faceId, personId: person.id);
    if (isClosed) return;

    result.fold(
      ok: (_) => emit(
        state.copyWith(
          clearSubmitting: true,
          clearSelectedPerson: true,
          face: state.face?.copyWith(person: person),
          assignedTo: person,
          clearActionFailure: true,
        ),
      ),
      err: (failure) => emit(state.copyWith(clearSubmitting: true, actionFailure: failure)),
    );
  }

  void _onMessageDismissed(ReassignMessageDismissed event, Emitter<ReassignState> emit) {
    emit(state.copyWith(clearActionFailure: true, clearAssignedTo: true));
  }

  @override
  Future<void> close() async {
    await _reload.close();
    return super.close();
  }
}

sealed class ReassignEvent {
  const ReassignEvent();
}

final class ReassignStarted extends ReassignEvent {
  const ReassignStarted();
}

final class ReassignRetryRequested extends ReassignEvent {
  const ReassignRetryRequested();
}

final class ReassignQueryChanged extends ReassignEvent {
  const ReassignQueryChanged(this.query);

  final String query;
}

final class ReassignPersonSelected extends ReassignEvent {
  const ReassignPersonSelected(this.personId);

  final int personId;
}

/// Moves the currently selected person.
final class ReassignConfirmationRequested extends ReassignEvent {
  const ReassignConfirmationRequested();
}

final class ReassignMessageDismissed extends ReassignEvent {
  const ReassignMessageDismissed();
}

class ReassignState {
  const ReassignState({
    this.loading = true,
    this.face,
    this.image,
    this.people = const [],
    this.query = '',
    this.selectedPersonId,
    this.submittingPersonId,
    this.loadFailure,
    this.actionFailure,
    this.assignedTo,
  });

  final bool loading;
  final FaceDetails? face;
  final LibraryImage? image;
  final List<PersonSummary> people;
  final String query;
  final int? selectedPersonId;
  final int? submittingPersonId;
  final AppFailure? loadFailure;
  final AppFailure? actionFailure;
  final PersonSummary? assignedTo;

  bool get submitting => submittingPersonId != null;

  PersonSummary? get selectedPerson {
    final id = selectedPersonId;
    if (id == null) return null;
    for (final person in people) {
      if (person.id == id) return person;
    }
    return null;
  }

  bool get canAssign => selectedPerson != null && !submitting && !loading && loadFailure == null;

  /// People excluding the face's current owner and the search query.
  List<PersonSummary> get visiblePeople {
    final needle = query.trim().toLowerCase();
    final currentPersonId = face?.person?.id;
    return [
      for (final person in people)
        if (person.id != currentPersonId && (needle.isEmpty || person.searchName.toLowerCase().contains(needle)))
          person,
    ];
  }

  ReassignState copyWith({
    bool? loading,
    FaceDetails? face,
    LibraryImage? image,
    List<PersonSummary>? people,
    String? query,
    int? selectedPersonId,
    bool clearSelectedPerson = false,
    int? submittingPersonId,
    bool clearSubmitting = false,
    AppFailure? loadFailure,
    bool clearLoadFailure = false,
    AppFailure? actionFailure,
    bool clearActionFailure = false,
    PersonSummary? assignedTo,
    bool clearAssignedTo = false,
  }) {
    return ReassignState(
      loading: loading ?? this.loading,
      face: face ?? this.face,
      image: image ?? this.image,
      people: people ?? this.people,
      query: query ?? this.query,
      selectedPersonId: clearSelectedPerson ? null : (selectedPersonId ?? this.selectedPersonId),
      submittingPersonId: clearSubmitting ? null : (submittingPersonId ?? this.submittingPersonId),
      loadFailure: clearLoadFailure ? null : (loadFailure ?? this.loadFailure),
      actionFailure: clearActionFailure ? null : (actionFailure ?? this.actionFailure),
      assignedTo: clearAssignedTo ? null : (assignedTo ?? this.assignedTo),
    );
  }
}
