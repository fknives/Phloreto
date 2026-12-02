import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:stream_transform/stream_transform.dart';

/// Loads a merge target and every other person, and owns the ordered selection.
class MergeBloc extends Bloc<MergeEvent, MergeState> {
  MergeBloc({required this.personId, required PeopleRepository repository})
    : _repository = repository,
      super(const MergeState()) {
    on<MergeStarted>(_onStarted);
    on<MergeRetryRequested>(_onRetry);
    on<MergeQueryChanged>(_onQueryChanged);
    on<MergePersonToggled>(_onPersonToggled);
    on<MergeRequested>(_onMergeRequested);
    on<MergeMessageDismissed>(_onMessageDismissed);
  }

  final int personId;
  final PeopleRepository _repository;

  final StreamController<void> _reload = StreamController<void>.broadcast();
  bool _watching = false;

  Future<void> _onStarted(MergeStarted event, Emitter<MergeState> emit) async {
    if (_watching) return;
    _watching = true;

    emit(state.copyWith(loading: true, clearLoadFailure: true));

    await emit.forEach(
      _reload.stream.startWith(null).switchMap((_) {
        return _repository
            .watchPerson(personId)
            .combineLatest(_repository.watch(), (target, people) => (target: target, people: people));
      }),
      onData: _stateFrom,
      onError: (Object error, StackTrace stackTrace) => state.copyWith(
        loading: false,
        loadFailure: PeopleFailure(AppFailureReason.readPeople, cause: error, stackTrace: stackTrace),
      ),
    );
  }

  MergeState _stateFrom(({AppResult<PersonSummary?> target, AppResult<List<PersonSummary>> people}) data) {
    final (:target, :people) = data;
    final targetFailure = target.fold(ok: (_) => null, err: (failure) => failure);
    final peopleFailure = people.fold(ok: (_) => null, err: (failure) => failure);
    final failure = targetFailure ?? peopleFailure;
    if (failure != null) {
      return state.copyWith(loading: false, loadFailure: failure);
    }

    final targetPerson = target.fold(ok: (person) => person, err: (_) => null);
    if (targetPerson == null) {
      return state.copyWith(loading: false, loadFailure: const NotFoundFailure(AppFailureReason.personNoLongerExists));
    }

    final peopleList = people.fold(ok: (value) => value, err: (_) => state.people);
    final available = {for (final person in peopleList) person.id};
    final selected = [
      for (final id in state.selectedIds)
        if (id != targetPerson.id && available.contains(id)) id,
    ];

    return state.copyWith(
      loading: false,
      target: targetPerson,
      people: peopleList,
      selectedIds: selected,
      clearLoadFailure: true,
    );
  }

  void _onRetry(MergeRetryRequested event, Emitter<MergeState> emit) {
    emit(state.copyWith(loading: true, clearLoadFailure: true));
    _reload.add(null);
  }

  void _onQueryChanged(MergeQueryChanged event, Emitter<MergeState> emit) {
    emit(state.copyWith(query: event.query, clearSubmitFailure: true));
  }

  void _onPersonToggled(MergePersonToggled event, Emitter<MergeState> emit) {
    if (state.submitting || event.personId == personId) return;
    if (!state.people.any((person) => person.id == event.personId)) return;

    final selected = [...state.selectedIds];
    if (!selected.remove(event.personId)) selected.add(event.personId);

    emit(state.copyWith(selectedIds: selected, clearSubmitFailure: true));
  }

  Future<void> _onMergeRequested(MergeRequested event, Emitter<MergeState> emit) async {
    if (!state.canMerge) return;

    final sources = List<int>.unmodifiable(state.selectedIds);
    emit(state.copyWith(submitting: true, clearSubmitFailure: true));

    final result = await _repository.merge(sourcePersonIds: sources, targetPersonId: personId);
    if (isClosed) return;

    result.fold(
      ok: (_) => emit(state.copyWith(submitting: false, merged: true)),
      err: (failure) => emit(state.copyWith(submitting: false, submitFailure: failure)),
    );
  }

  void _onMessageDismissed(MergeMessageDismissed event, Emitter<MergeState> emit) {
    emit(state.copyWith(clearSubmitFailure: true));
  }

  @override
  Future<void> close() async {
    await _reload.close();
    return super.close();
  }
}

sealed class MergeEvent {
  const MergeEvent();
}

final class MergeStarted extends MergeEvent {
  const MergeStarted();
}

final class MergeRetryRequested extends MergeEvent {
  const MergeRetryRequested();
}

final class MergeQueryChanged extends MergeEvent {
  const MergeQueryChanged(this.query);

  final String query;
}

final class MergePersonToggled extends MergeEvent {
  const MergePersonToggled(this.personId);

  final int personId;
}

final class MergeRequested extends MergeEvent {
  const MergeRequested();
}

final class MergeMessageDismissed extends MergeEvent {
  const MergeMessageDismissed();
}

class MergeState {
  const MergeState({
    this.loading = true,
    this.target,
    this.people = const [],
    this.query = '',
    this.selectedIds = const [],
    this.submitting = false,
    this.merged = false,
    this.loadFailure,
    this.submitFailure,
  });

  final bool loading;
  final PersonSummary? target;
  final List<PersonSummary> people;
  final String query;

  /// Selection order is the chain order used for D22 inheritance.
  final List<int> selectedIds;

  final bool submitting;
  final bool merged;
  final AppFailure? loadFailure;
  final AppFailure? submitFailure;

  bool get canMerge => target != null && selectedIds.isNotEmpty && !submitting && !loading && loadFailure == null;

  /// Every person except the target.
  List<PersonSummary> get candidates => [
    for (final person in people)
      if (person.id != target?.id) person,
  ];

  List<PersonSummary> get visiblePeople {
    final needle = query.trim().toLowerCase();
    return [
      for (final person in candidates)
        if (needle.isEmpty || person.searchName.toLowerCase().contains(needle)) person,
    ];
  }

  List<PersonSummary> get selectedPeople {
    final byId = {for (final person in people) person.id: person};
    return [
      for (final id in selectedIds)
        if (byId[id] != null) byId[id]!,
    ];
  }

  MergeState copyWith({
    bool? loading,
    PersonSummary? target,
    List<PersonSummary>? people,
    String? query,
    List<int>? selectedIds,
    bool? submitting,
    bool? merged,
    AppFailure? loadFailure,
    bool clearLoadFailure = false,
    AppFailure? submitFailure,
    bool clearSubmitFailure = false,
  }) {
    return MergeState(
      loading: loading ?? this.loading,
      target: target ?? this.target,
      people: people ?? this.people,
      query: query ?? this.query,
      selectedIds: selectedIds ?? this.selectedIds,
      submitting: submitting ?? this.submitting,
      merged: merged ?? this.merged,
      loadFailure: clearLoadFailure ? null : (loadFailure ?? this.loadFailure),
      submitFailure: clearSubmitFailure ? null : (submitFailure ?? this.submitFailure),
    );
  }
}
