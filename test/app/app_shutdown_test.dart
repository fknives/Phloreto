import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/app/app_shutdown.dart';

import '../support/fake_library_session.dart';
import '../support/library_fakes.dart';
import '../support/sync_fakes.dart';

void main() {
  late List<String> events;

  setUp(() {
    events = <String>[];
  });

  group('run', () {
    test(
      'Given a running scan and open library When shutdown runs Then the scan, library and storage close in order',
      () async {
        final shutdown = AppShutdown(
          scan: FakeScanService(onDispose: () => events.add('scan')),
          library: FakeLibraryRepository(onDispose: () => events.add('library')),
          session: FakeLibrarySession(events),
        );

        await shutdown.run();

        expect(events, ['scan', 'library', 'storage']);
      },
    );

    test('Given overlapping shutdown runs When run twice Then teardown executes once', () async {
      final shutdown = AppShutdown(
        scan: FakeScanService(onDispose: () => events.add('scan')),
        library: FakeLibraryRepository(onDispose: () => events.add('library')),
        session: FakeLibrarySession(events),
      );

      await Future.wait([shutdown.run(), shutdown.run()]);
      await shutdown.run();

      expect(events, ['scan', 'library', 'storage']);
    });

    test('Given a failing scan teardown When shutdown runs Then later steps still execute', () async {
      final shutdown = AppShutdown(
        scan: FakeScanService(
          onDispose: () {
            events.add('scan');
            throw StateError('scan teardown failed');
          },
        ),
        library: FakeLibraryRepository(onDispose: () => events.add('library')),
        session: FakeLibrarySession(events),
      );

      await shutdown.run();

      expect(events, ['scan', 'library', 'storage']);
    });

    test('Given a blocked scan teardown When the timeout elapses Then shutdown returns after the scan step', () async {
      final blocked = Completer<void>();
      final shutdown = AppShutdown(
        scan: FakeScanService(onDispose: () => events.add('scan'), disposeBlock: blocked.future),
        library: FakeLibraryRepository(onDispose: () => events.add('library')),
        session: FakeLibrarySession(events),
        timeout: const Duration(milliseconds: 20),
      );

      await shutdown.run();

      expect(events, ['scan']);
      blocked.complete();
    });
  });
}
