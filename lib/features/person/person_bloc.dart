import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/domain/domain.dart';

/// Loads one person and their gallery, and keeps both in sync with storage.
class PersonBloc extends Bloc<PersonEvent, PersonState> {
  PersonBloc({required this.personId, required PeopleRepository repository})
    : _repository = repository,
      super(const PersonState()) {
    on<PersonStarted>(_onStarted);
    on<PersonRetryRequested>(_onRetry);
    on<PersonRenameRequested>(_onRename);
    on<PersonRenameFailureShown>(_onRenameFailureShown);
    on<PersonPinRequested>(_onPin);
    on<PersonPinFailureShown>(_onPinFailureShown);
    on<PersonSortChanged>(_onSortChanged);
    on<_PersonDataReceived>(_onPersonData);
    on<_PersonImagesReceived>(_onImagesData);
  }

  final int personId;
  final PeopleRepository _repository;

  StreamSubscription<AppResult<PersonSummary?>>? _personSubscription;
  StreamSubscription<AppResult<List<LibraryImage>>>? _imagesSubscription;
  int _imageGeneration = 0;
  bool _watching = false;

  void _onStarted(PersonStarted event, Emitter<PersonState> emit) {
    if (_watching) return;
    _watching = true;

    // emit(state.copyWith(loading: true));
    emit(state.copyWith(loading: true, imagesLoading: true));
    _subscribePerson();
    _subscribeImages(state.order);
  }

  void _subscribePerson() {
    unawaited(_personSubscription?.cancel());
    _personSubscription = _repository
        .watchPerson(personId)
        .listen(
          (result) => add(_PersonDataReceived(result)),
          onError: (Object error, StackTrace stackTrace) => add(
            _PersonDataReceived(
              Err<PersonSummary?, AppFailure>(
                PeopleFailure(AppFailureReason.readPerson, cause: error, stackTrace: stackTrace),
              ),
            ),
          ),
        );
  }

  void _subscribeImages(ImageOrder order) {
    final generation = ++_imageGeneration;
    unawaited(_imagesSubscription?.cancel());
    _imagesSubscription = _repository
        .watchImagesForPerson(personId, order: order)
        .listen(
          (result) => add(_PersonImagesReceived(generation, result)),
          onError: (Object error, StackTrace stackTrace) => add(
            _PersonImagesReceived(
              generation,
              Err<List<LibraryImage>, AppFailure>(
                PeopleFailure(AppFailureReason.readPersonImages, cause: error, stackTrace: stackTrace),
              ),
            ),
          ),
        );
  }

  void _onPersonData(_PersonDataReceived event, Emitter<PersonState> emit) {
    switch (event.result) {
      case Ok(value: final person?):
        emit(state.copyWith(loading: false, person: person, clearFailure: true));
      case Ok():
        emit(
          PersonState(
            loading: false,
            person: null,
            images: state.images,
            imagesLoading: state.imagesLoading,
            failure: const NotFoundFailure(AppFailureReason.personNoLongerExists),
            imagesFailure: state.imagesFailure,
            renaming: state.renaming,
            renameFailure: state.renameFailure,
            pinning: state.pinning,
            pinFailure: state.pinFailure,
            order: state.order,
          ),
        );
      case Err(:final failure):
        emit(state.copyWith(loading: false, failure: failure));
    }
  }

  void _onImagesData(_PersonImagesReceived event, Emitter<PersonState> emit) {
    if (event.generation != _imageGeneration) return;

    switch (event.result) {
      case Ok(:final value):
        emit(state.copyWith(images: value, imagesLoading: false, clearImagesFailure: true));
      case Err(:final failure):
        emit(state.copyWith(images: state.images, imagesFailure: failure, imagesLoading: false));
    }
  }

  Future<void> _onRetry(PersonRetryRequested event, Emitter<PersonState> emit) async {
    emit(
      state.copyWith(loading: state.person == null, imagesLoading: true, clearFailure: true, clearImagesFailure: true),
    );
    _subscribePerson();
    _subscribeImages(state.order);
  }

  Future<void> _onRename(PersonRenameRequested event, Emitter<PersonState> emit) async {
    final name = _normalizeName(event.name);
    final person = state.person;
    if (person == null || name == person.name?.trim()) return;

    emit(state.copyWith(renaming: true, clearRenameFailure: true));

    final result = await _repository.rename(personId, name);
    if (isClosed) return;
    switch (result) {
      case Ok():
        emit(
          state.copyWith(
            renaming: false,
            person: PersonSummary(
              id: person.id,
              name: name,
              isPinned: name == null ? person.isPinned : true,
              avatar: person.avatar,
            ),
          ),
        );
      case Err(:final failure):
        emit(state.copyWith(renaming: false, renameFailure: failure));
    }
  }

  static String? _normalizeName(String? name) {
    final trimmed = name?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  void _onRenameFailureShown(PersonRenameFailureShown event, Emitter<PersonState> emit) {
    emit(state.copyWith(clearRenameFailure: true));
  }

  Future<void> _onPin(PersonPinRequested event, Emitter<PersonState> emit) async {
    final person = state.person;
    if (person == null || person.isPinned == event.pinned) return;

    emit(state.copyWith(pinning: true, clearPinFailure: true));

    final result = await _repository.setPinned(personId, event.pinned);
    if (isClosed) return;

    switch (result) {
      case Ok():
        final current = state.person;
        emit(state.copyWith(pinning: false, person: current?.copyWith(isPinned: event.pinned)));
      case Err(:final failure):
        emit(state.copyWith(pinning: false, pinFailure: failure));
    }
  }

  void _onPinFailureShown(PersonPinFailureShown event, Emitter<PersonState> emit) {
    emit(state.copyWith(clearPinFailure: true));
  }

  void _onSortChanged(PersonSortChanged event, Emitter<PersonState> emit) {
    if (state.order == event.order) return;
    emit(state.copyWith(order: event.order, imagesLoading: true, clearImagesFailure: true));
    _subscribeImages(event.order);
  }

  @override
  Future<void> close() async {
    _imageGeneration++;
    await _personSubscription?.cancel();
    await _imagesSubscription?.cancel();
    return super.close();
  }
}

sealed class PersonEvent {
  const PersonEvent();
}

final class PersonStarted extends PersonEvent {
  const PersonStarted();
}

final class PersonRetryRequested extends PersonEvent {
  const PersonRetryRequested();
}

final class PersonRenameRequested extends PersonEvent {
  const PersonRenameRequested(this.name);

  final String? name;
}

final class PersonRenameFailureShown extends PersonEvent {
  const PersonRenameFailureShown();
}

final class PersonPinRequested extends PersonEvent {
  const PersonPinRequested(this.pinned);

  final bool pinned;
}

final class PersonPinFailureShown extends PersonEvent {
  const PersonPinFailureShown();
}

final class PersonSortChanged extends PersonEvent {
  const PersonSortChanged(this.order);

  final ImageOrder order;
}

final class _PersonDataReceived extends PersonEvent {
  const _PersonDataReceived(this.result);

  final AppResult<PersonSummary?> result;
}

final class _PersonImagesReceived extends PersonEvent {
  const _PersonImagesReceived(this.generation, this.result);

  final int generation;
  final AppResult<List<LibraryImage>> result;
}

class PersonState {
  const PersonState({
    this.loading = true,
    this.imagesLoading = false,
    this.person,
    this.images = const [],
    this.failure,
    this.imagesFailure,
    this.renaming = false,
    this.renameFailure,
    this.pinning = false,
    this.pinFailure,
    this.order = ImageOrder.name,
  });

  final bool loading;
  final bool imagesLoading;
  final PersonSummary? person;
  final List<LibraryImage> images;
  final AppFailure? failure;
  final AppFailure? imagesFailure;
  final bool renaming;
  final AppFailure? renameFailure;
  final bool pinning;
  final AppFailure? pinFailure;
  final ImageOrder order;

  PersonState copyWith({
    bool? loading,
    bool? imagesLoading,
    PersonSummary? person,
    List<LibraryImage>? images,
    AppFailure? failure,
    bool clearFailure = false,
    AppFailure? imagesFailure,
    bool clearImagesFailure = false,
    bool? renaming,
    AppFailure? renameFailure,
    bool clearRenameFailure = false,
    bool? pinning,
    AppFailure? pinFailure,
    bool clearPinFailure = false,
    ImageOrder? order,
  }) {
    return PersonState(
      loading: loading ?? this.loading,
      imagesLoading: imagesLoading ?? this.imagesLoading,
      person: person ?? this.person,
      images: images ?? this.images,
      failure: clearFailure ? null : (failure ?? this.failure),
      imagesFailure: clearImagesFailure ? null : (imagesFailure ?? this.imagesFailure),
      renaming: renaming ?? this.renaming,
      renameFailure: clearRenameFailure ? null : (renameFailure ?? this.renameFailure),
      pinning: pinning ?? this.pinning,
      pinFailure: clearPinFailure ? null : (pinFailure ?? this.pinFailure),
      order: order ?? this.order,
    );
  }
}
