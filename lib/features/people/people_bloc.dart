import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:stream_transform/stream_transform.dart';

/// Keeps the people grid in sync with storage.
class PeopleBloc extends Bloc<PeopleEvent, PeopleState> {
  PeopleBloc(this._repository) : super(const PeopleState()) {
    on<PeopleStarted>(_onStarted);
    on<PeopleRefreshRequested>(_onRefresh);
  }

  final PeopleRepository _repository;

  /// Emits a refresh trigger; `switchMap` drops the previous watch.
  final StreamController<void> _reload = StreamController<void>.broadcast();

  Future<void> _onStarted(PeopleStarted event, Emitter<PeopleState> emit) async {
    emit(PeopleState(loading: true, people: state.people));

    final watches = _reload.stream.startWith(null).switchMap((_) => _repository.watch());

    await emit.onEach(
      watches,
      onData: (result) => emit(
        result.fold(
          ok: (people) => PeopleState(loading: false, people: people),
          err: (failure) => PeopleState(loading: false, people: state.people, failure: failure),
        ),
      ),
      onError: (Object error, StackTrace stackTrace) => emit(
        PeopleState(
          loading: false,
          people: state.people,
          failure: PeopleFailure(AppFailureReason.readPeople, cause: error, stackTrace: stackTrace),
        ),
      ),
    );
  }

  void _onRefresh(PeopleRefreshRequested event, Emitter<PeopleState> emit) {
    emit(PeopleState(loading: true, people: state.people));
    _reload.add(null);
  }

  @override
  Future<void> close() async {
    await _reload.close();
    return super.close();
  }
}

sealed class PeopleEvent {
  const PeopleEvent();
}

final class PeopleStarted extends PeopleEvent {
  const PeopleStarted();
}

final class PeopleRefreshRequested extends PeopleEvent {
  const PeopleRefreshRequested();
}

class PeopleState {
  const PeopleState({this.loading = true, this.people = const [], this.failure});

  final bool loading;
  final List<PersonSummary> people;
  final AppFailure? failure;
}
