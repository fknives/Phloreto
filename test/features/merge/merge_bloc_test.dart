import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/merge/merge_bloc.dart';

import '../../support/people_fakes.dart';

void main() {
  late FakePeopleRepository people;
  late MergeBloc sut;

  setUp(() {
    people = FakePeopleRepository(targetResult: const Ok(_alice), peopleResult: const Ok(_people));
    sut = MergeBloc(personId: 1, repository: people);
  });

  tearDown(() async {
    await sut.close();
    await people.dispose();
  });

  group('start', () {
    test('Given a target and candidates When started Then the target is loaded and excluded from candidates', () async {
      sut.add(const MergeStarted());
      await pumpEventQueue();

      expect(people.watchedPersonId, 1);
      expect(sut.state.loading, isFalse);
      expect(sut.state.target, _alice);
      expect(sut.state.candidates, [_bob, _carol]);
      expect(sut.state.visiblePeople, [_bob, _carol]);
      expect(sut.state.canMerge, isFalse);
    });

    test('Given a missing target When started Then a not-found failure is reported', () async {
      people.personResult = const Ok(null);
      people.peopleResult = const Ok([_bob]);

      sut.add(const MergeStarted());
      await pumpEventQueue();

      expect(sut.state.loadFailure, isA<NotFoundFailure>());
      expect((sut.state.loadFailure! as NotFoundFailure).reason, AppFailureReason.personNoLongerExists);
      expect(sut.state.loading, isFalse);
    });
  });

  group('retry', () {
    test('Given a person read failure When retried after the target returns Then the target loads', () async {
      people.personResult = Err(PeopleFailure(AppFailureReason.readPerson));
      sut.add(const MergeStarted());
      await pumpEventQueue();
      expect(sut.state.loadFailure, isA<PeopleFailure>());

      people.personResult = const Ok(_alice);
      final loaded = sut.stream.firstWhere((state) => state.target != null);
      sut.add(const MergeRetryRequested());
      await loaded;
      await pumpEventQueue();

      expect(sut.state.target, _alice);
      expect(sut.state.loadFailure, isNull);
    });
  });

  group('loaded target', () {
    setUp(() async {
      sut.add(const MergeStarted());
      await pumpEventQueue();
    });

    group('person toggled', () {
      test('Given a loaded target When two candidates are toggled Then they are selected in chain order', () async {
        sut.add(const MergePersonToggled(2));
        await pumpEventQueue();
        sut.add(const MergePersonToggled(3));
        await pumpEventQueue();

        expect(sut.state.selectedIds, [2, 3]);
        expect(sut.state.selectedPeople, [_bob, _carol]);
        expect(sut.state.canMerge, isTrue);
      });

      test('Given a selected candidate When toggled again Then it is removed from the selection', () async {
        sut.add(const MergePersonToggled(2));
        await pumpEventQueue();
        sut.add(const MergePersonToggled(3));
        await pumpEventQueue();

        sut.add(const MergePersonToggled(2));
        await pumpEventQueue();

        expect(sut.state.selectedIds, [3]);
        expect(sut.state.selectedPeople, [_carol]);
      });

      test('Given a loaded target When the target is toggled Then the selection stays empty', () async {
        sut.add(const MergePersonToggled(1));
        await pumpEventQueue();

        expect(sut.state.selectedIds, isEmpty);
      });

      test('Given a submit failure When a candidate is toggled Then the failure is cleared', () async {
        people.mergeResult = Err(PeopleFailure(AppFailureReason.mergePeople));
        sut.add(const MergePersonToggled(2));
        await pumpEventQueue();
        sut.add(const MergeRequested());
        await pumpEventQueue();
        expect(sut.state.submitFailure, isNotNull);

        sut.add(const MergePersonToggled(3));
        await pumpEventQueue();

        expect(sut.state.submitFailure, isNull);
      });
    });

    group('query changed', () {
      test('Given hidden selections When the query matches a candidate Then only that candidate is visible', () async {
        sut.add(const MergePersonToggled(2));
        await pumpEventQueue();
        sut.add(const MergePersonToggled(3));
        await pumpEventQueue();

        sut.add(const MergeQueryChanged('bo'));
        await pumpEventQueue();

        expect(sut.state.visiblePeople, [_bob]);
        expect(sut.state.selectedIds, [2, 3]);
      });

      test('Given a submit failure When the query changes Then the failure is cleared', () async {
        people.mergeResult = Err(PeopleFailure(AppFailureReason.mergePeople));
        sut.add(const MergePersonToggled(2));
        await pumpEventQueue();
        sut.add(const MergeRequested());
        await pumpEventQueue();
        expect(sut.state.submitFailure, isNotNull);

        sut.add(const MergeQueryChanged('bo'));
        await pumpEventQueue();

        expect(sut.state.submitFailure, isNull);
      });
    });

    group('watch errors', () {
      test('Given a loaded target When the people watch errors Then the read failure is stored', () async {
        people.peopleUpdates.addError(StateError('watch failed'));
        await pumpEventQueue();

        expect(sut.state.loadFailure, isA<PeopleFailure>());
        expect((sut.state.loadFailure! as PeopleFailure).reason, AppFailureReason.readPeople);
      });
    });

    group('person updates', () {
      test('Given selected people When an update removes one Then it is removed from the selection', () async {
        sut.add(const MergePersonToggled(2));
        await pumpEventQueue();
        sut.add(const MergePersonToggled(3));
        await pumpEventQueue();

        people.people = const [_alice, _bob];
        people.peopleUpdates.add(const Ok([_alice, _bob]));
        await pumpEventQueue();

        expect(sut.state.selectedIds, [2]);
      });
    });

    group('message dismissed', () {
      test('Given a merge failure When the message is dismissed Then the failure is cleared', () async {
        people.mergeResult = Err(PeopleFailure(AppFailureReason.mergePeople));
        sut.add(const MergePersonToggled(2));
        await pumpEventQueue();
        sut.add(const MergeRequested());
        await pumpEventQueue();
        expect(sut.state.submitFailure, isNotNull);

        sut.add(const MergeMessageDismissed());
        await pumpEventQueue();

        expect(sut.state.submitFailure, isNull);
      });
    });

    group('merge requested', () {
      test('Given selected candidates When merge is requested Then the sources are forwarded in chain order', () async {
        sut.add(const MergePersonToggled(3));
        await pumpEventQueue();
        sut.add(const MergePersonToggled(2));
        await pumpEventQueue();

        sut.add(const MergeRequested());
        await pumpEventQueue();

        expect(people.mergeCalls.single.sources, [3, 2]);
        expect(people.mergeCalls.single.target, 1);
        expect(sut.state.merged, isTrue);
        expect(sut.state.submitting, isFalse);
      });

      test(
        'Given a failing repository When merge is requested Then the selection is kept and the failure is stored',
        () async {
          people.mergeResult = Err(PeopleFailure(AppFailureReason.mergePeople));
          sut.add(const MergePersonToggled(2));
          await pumpEventQueue();

          sut.add(const MergeRequested());
          await pumpEventQueue();

          expect(sut.state.submitFailure, isA<PeopleFailure>());
          expect((sut.state.submitFailure! as PeopleFailure).reason, AppFailureReason.mergePeople);
          expect(sut.state.selectedIds, [2]);
          expect(sut.state.submitting, isFalse);
          expect(sut.state.merged, isFalse);
        },
      );
    });
  });
}

const _alice = PersonSummary(id: 1, name: 'Alice', isPinned: true);
const _bob = PersonSummary(id: 2, name: 'Bob', isPinned: false);
const _carol = PersonSummary(id: 3, name: 'Carol', isPinned: false);
const _people = [_alice, _bob, _carol];
