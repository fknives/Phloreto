import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/merge/merge_page.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:provider/provider.dart';

import '../../support/image_fakes.dart';
import '../../support/people_fakes.dart';

void main() {
  late FakePeopleRepository people;
  late Widget widgetUnderTest;

  Widget buildPage() {
    return MultiProvider(
      providers: [
        Provider<PeopleRepository>.value(value: people),
        Provider<ImageResolver>.value(value: const FakeImageResolver.transparent()),
      ],
      child: MaterialApp(
        theme: AppTheme.dark,
        initialRoute: '/merge',
        routes: {'/': (_) => const _HostScreen(), '/merge': (_) => const MergePage(personId: 1)},
      ),
    );
  }

  setUp(() {
    people = FakePeopleRepository(personResult: const Ok(_alice), people: _people);
    widgetUnderTest = buildPage();
    addTearDown(people.dispose);
  });

  group('selection', () {
    testWidgets('Given a loaded target When sources are toggled Then the preview and CTA follow the selection', (
      tester,
    ) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Bob'));
      await tester.pump();
      await tester.tap(find.text('Carol'));
      await tester.pump();

      expect(find.text('Merge 2 into Alice'), findsOneWidget);
      expect(find.text('Bob, Carol'), findsOneWidget);
      expect(tester.widget<AppButton>(find.byType(AppButton)).onPressed, isNotNull);
    });
  });

  group('search', () {
    testWidgets('Given no matching people When a query is entered Then the no-results message is shown', (
      tester,
    ) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump();

      expect(find.text('No people match your search.'), findsOneWidget);
    });

    testWidgets('Given a selected source When the query hides it Then it stays selected in the preview', (
      tester,
    ) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Carol'));
      await tester.pump();

      await tester.enterText(find.byType(TextField), 'bo');
      await tester.pump();

      expect(find.byType(AppMediaRow), findsOneWidget);
      expect(find.text('Bob'), findsOneWidget);
      expect(find.text('Carol'), findsOneWidget);
      expect(find.text('Merge 1 into Alice'), findsOneWidget);
    });
  });

  group('merge', () {
    testWidgets(
      'Given a failing repository When merge is requested Then the failure is shown and the selection stays',
      (tester) async {
        people.mergeResult = Err(PeopleFailure(AppFailureReason.mergePeople));
        await tester.pumpWidget(widgetUnderTest);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Bob'));
        await tester.pump();
        await tester.tap(find.text('Merge 1 into Alice'));
        await tester.pumpAndSettle();

        expect(find.text('Could not merge these people.'), findsOneWidget);
        expect(find.text('Merge 1 into Alice'), findsOneWidget);
      },
    );

    testWidgets('Given a successful merge When it completes Then the page pops to the host', (tester) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bob'));
      await tester.pump();
      await tester.tap(find.text('Merge 1 into Alice'));
      await tester.pumpAndSettle();

      expect(find.text('host'), findsOneWidget);
    });
  });

  group('layout', () {
    testWidgets('Given many people When the rows scroll Then the preview and search stay fixed', (tester) async {
      people.people = [
        _alice,
        for (var index = 0; index < 100; index++)
          PersonSummary(id: 100 + index, name: 'Person $index', isPinned: false),
      ];
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      final targetBefore = tester.getTopLeft(find.text('target · keeps the name, avatar and pin')).dy;
      final searchBefore = tester.getTopLeft(find.byType(TextField)).dy;

      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pump();

      expect(tester.getTopLeft(find.text('target · keeps the name, avatar and pin')).dy, closeTo(targetBefore, 0.5));
      expect(tester.getTopLeft(find.byType(TextField)).dy, closeTo(searchBefore, 0.5));
    });

    testWidgets('Given many people and large text When the page renders Then it does not overflow', (tester) async {
      people.people = [
        _alice,
        for (var index = 0; index < 100; index++)
          PersonSummary(id: 100 + index, name: 'Person $index', isPinned: false),
      ];
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Search people'), findsOneWidget);
    });
  });

  group('loading', () {
    testWidgets('Given a target that has not loaded When the page renders Then a spinner is shown', (tester) async {
      people.never = true;

      await tester.pumpWidget(widgetUnderTest);
      await tester.pump();

      expect(find.byType(PetalSpinner), findsOneWidget);
      expect(find.text('Merge persons'), findsOneWidget);
    });

    testWidgets('Given a target load failure When the page renders Then the error and retry are shown', (tester) async {
      people.personResult = Err(PeopleFailure(AppFailureReason.readPerson));

      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.text('Could not open this person'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });
  });

  group('navigation', () {
    testWidgets('Given the page is open When Escape is pressed Then the page closes', (tester) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextField));
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(find.text('host'), findsOneWidget);
    });
  });
}

class _HostScreen extends StatelessWidget {
  const _HostScreen();

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('host')));
}

const _box = ImageBox(x1: 0, y1: 0, x2: 10, y2: 10);

const _alice = PersonSummary(
  id: 1,
  name: 'Alice',
  isPinned: true,
  avatar: PersonAvatar(faceId: 1, relativePath: 'face-1.jpg', box: _box, imageWidth: 10, imageHeight: 10),
);

const _bob = PersonSummary(
  id: 2,
  name: 'Bob',
  isPinned: false,
  avatar: PersonAvatar(faceId: 2, relativePath: 'face-2.jpg', box: _box, imageWidth: 10, imageHeight: 10),
);

const _carol = PersonSummary(id: 3, name: 'Carol', isPinned: false);
const _people = [_alice, _bob, _carol];
