import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/people/people_page.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:provider/provider.dart';

import '../../support/image_fakes.dart';
import '../../support/people_fakes.dart';

void main() {
  late FakePeopleRepository people;
  late GoRouter router;
  late Widget widgetUnderTest;

  Widget buildPage() {
    return MultiProvider(
      providers: [
        Provider<PeopleRepository>.value(value: people),
        Provider<ImageResolver>.value(value: const FakeImageResolver.transparent()),
      ],
      child: MaterialApp.router(theme: AppTheme.dark, routerConfig: router),
    );
  }

  setUp(() {
    people = FakePeopleRepository(peopleResult: const Ok(_people));
    router = _buildRouter();
    widgetUnderTest = buildPage();
    addTearDown(people.dispose);
    addTearDown(router.dispose);
  });

  group('content', () {
    testWidgets('Given no people When the page renders Then the empty state is shown', (tester) async {
      people.peopleResult = const Ok(<PersonSummary>[]);

      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.text('No people yet'), findsOneWidget);
      expect(find.text('Go to sync'), findsOneWidget);
    });

    testWidgets('Given the empty state When Go to sync is tapped Then the sync route opens', (tester) async {
      people.peopleResult = const Ok(<PersonSummary>[]);
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Go to sync'));
      await tester.pumpAndSettle();

      expect(find.text('sync page'), findsOneWidget);
    });
  });

  group('loading', () {
    testWidgets('Given people that have not loaded When the page renders Then a spinner is shown', (tester) async {
      people.never = true;

      await tester.pumpWidget(widgetUnderTest);
      await tester.pump();

      expect(find.byType(PetalSpinner), findsOneWidget);
    });

    testWidgets('Given a people read failure When the page renders Then the error and retry are shown', (tester) async {
      people.peopleResult = const Err(StorageFailure(AppFailureReason.couldNotOpenLibraryDatabase));

      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      expect(find.text('Could not read people'), findsOneWidget);
      expect(find.text('Could not open the library database.'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });
  });

  group('retry', () {
    testWidgets('Given a people read failure When Try again is tapped Then the people are reloaded', (tester) async {
      people.peopleResult = const Err(StorageFailure(AppFailureReason.couldNotOpenLibraryDatabase));
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      people.peopleResult = const Ok(_people);
      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pumpAndSettle();

      expect(people.watchCalls, 2);
      expect(find.text('Alice'), findsOneWidget);
    });
  });

  group('navigation', () {
    testWidgets('Given the people list When a person is tapped Then the person route opens', (tester) async {
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Alice'));
      await tester.pumpAndSettle();

      expect(find.text('person 1'), findsOneWidget);
    });
  });

  group('updates', () {
    testWidgets('Given an emitted people update When it arrives Then the grid rebuilds', (tester) async {
      people.peopleResult = const Ok([PersonSummary(id: 1, name: 'Alice', isPinned: false)]);
      await tester.pumpWidget(widgetUnderTest);
      await tester.pumpAndSettle();
      expect(find.text('Bob'), findsNothing);

      people.emit(
        const Ok([
          PersonSummary(id: 1, name: 'Alice', isPinned: false),
          PersonSummary(id: 2, name: 'Bob', isPinned: false),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bob'), findsOneWidget);
    });
  });
}

GoRouter _buildRouter() {
  return GoRouter(
    initialLocation: '/people',
    routes: [
      GoRoute(
        path: '/sync',
        builder: (context, state) => const Scaffold(body: Text('sync page')),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) => const _HostScreen(),
        routes: [
          GoRoute(
            path: 'people',
            builder: (context, state) => const PeoplePage(),
            routes: [
              GoRoute(
                path: ':personId',
                builder: (context, state) => Scaffold(body: Text('person ${state.pathParameters['personId']}')),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

class _HostScreen extends StatelessWidget {
  const _HostScreen();

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('host')));
}

const _people = [
  PersonSummary(id: 1, name: 'Alice', isPinned: true),
  PersonSummary(id: 2, name: null, isPinned: false),
];
