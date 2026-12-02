import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/people/people_bloc.dart';

import '../../support/people_fakes.dart';

void main() {
  late FakePeopleRepository repository;
  late PeopleBloc sut;

  Future<void> start() async {
    sut.add(const PeopleStarted());
    await pumpEventQueue();
  }

  setUp(() {
    repository = FakePeopleRepository(peopleResult: const Ok(_people));
    sut = PeopleBloc(repository);
  });

  tearDown(() async {
    await sut.close();
    await repository.dispose();
  });

  group('start', () {
    test('Given stored people When started Then they are emitted', () async {
      await start();

      expect(sut.state.people, _people);
      expect(sut.state.loading, isFalse);
      expect(sut.state.failure, isNull);
    });

    test('Given a people read failure When started Then the failure is stored', () async {
      repository.peopleResult = Err(StorageFailure(AppFailureReason.couldNotOpenLibraryDatabase));

      await start();

      expect(sut.state.people, isEmpty);
      expect(sut.state.failure, isA<StorageFailure>());
      expect((sut.state.failure! as StorageFailure).reason, AppFailureReason.couldNotOpenLibraryDatabase);
    });
  });

  group('loaded people', () {
    setUp(start);

    group('updates', () {
      test('Given loaded people When an update arrives Then the people are replaced', () async {
        repository.emit(const Ok([_alice, _bob]));

        await pumpEventQueue();

        expect(sut.state.people, [_alice, _bob]);
      });

      test('Given loaded people When the watch errors Then the read failure is stored and people are kept', () async {
        repository.peopleUpdates.addError(StateError('watch failed'));

        await pumpEventQueue();

        expect(sut.state.people, _people);
        expect(sut.state.failure, isA<PeopleFailure>());
        expect((sut.state.failure! as PeopleFailure).reason, AppFailureReason.readPeople);
      });
    });
  });
}

const _alice = PersonSummary(id: 1, name: 'Alice', isPinned: true);
const _bob = PersonSummary(id: 2, name: 'Bob', isPinned: false);
const _carol = PersonSummary(id: 3, name: 'Carol', isPinned: false);
const _people = [_alice, _bob, _carol];
