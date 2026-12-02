import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/data/sources/sources.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/platform/app_log.dart';
import 'package:phloreto/platform/noop_app_log.dart';
import 'package:phloreto_storage/phloreto_storage.dart';

import '../../support/fake_storage.dart';

void main() {
  late FakeStorage fakeStorage;
  late FakeStorageOpener opener;
  late LibrarySession sut;

  setUp(() {
    fakeStorage = FakeStorage();
    opener = FakeStorageOpener(fakeStorage);
    sut = LibrarySession(openStorage: opener.call, log: NoopAppLog());

    addTearDown(sut.close);
    addTearDown(fakeStorage.dispose);
  });

  group('ensureOpen', () {
    test('Given a closed session When a folder is opened Then the storage and recognition are exposed', () async {
      await sut.ensureOpen('/photos');

      expect(sut.isOpen, isTrue);
      expect(opener.calls, 1);
      expect(await sut.storageFor('/photos'), same(fakeStorage));
      expect(sut.recognition, RecognitionConfig.defaults);
    });

    test('Given an open session When the same folder is opened again Then storage is reused', () async {
      await sut.ensureOpen('/photos');
      final storage = await sut.storageFor('/photos');

      final reopened = await sut.ensureOpen('/photos');

      expect(reopened.storage, same(storage));
      expect(opener.calls, 1);
      expect(fakeStorage.closeCalls, 0);
    });

    test('Given an open session When another folder is opened Then the old storage is closed and replaced', () async {
      await sut.ensureOpen('/photos');

      await sut.ensureOpen('/other');

      expect(opener.calls, 2);
      expect(fakeStorage.closeCalls, 1);
      expect(sut.isOpen, isTrue);
    });

    test('Given updated recognition settings When a folder is opened Then the settings are forwarded', () async {
      const config = RecognitionConfig(nmsThreshold: 0.5);
      sut.updateRecognition(config);

      await sut.ensureOpen('/photos');

      expect(opener.lastRecognition, config);
    });

    test('Given an explicit config When a folder is opened Then it overrides the session config', () async {
      const config = RecognitionConfig(minScore: 0.6);

      await sut.ensureOpen('/photos', config: config);

      expect(opener.lastRecognition, config);
    });
  });

  group('storageFor', () {
    test('Given a closed session When storage is requested Then the folder is opened first', () async {
      final storage = await sut.storageFor('/photos');

      expect(storage, same(fakeStorage));
      expect(opener.calls, 1);
      expect(sut.isOpen, isTrue);
    });
  });

  group('close', () {
    test('Given an open session When it is closed Then storage is closed and the session is empty', () async {
      await sut.ensureOpen('/photos');

      await sut.close();

      expect(fakeStorage.closeCalls, 1);
      expect(sut.isOpen, isFalse);
    });

    test('Given a closed session When it is closed again Then storage is not closed twice', () async {
      await sut.close();

      expect(fakeStorage.closeCalls, 0);
      expect(sut.isOpen, isFalse);
    });
  });

  group('withStorage', () {
    test('Given an open session When an action runs Then its value is returned', () async {
      await sut.ensureOpen('/photos');

      final result = await sut.withStorage(
        const SettingsFailure(AppFailureReason.noLibraryOpen),
        (error, stackTrace) => SettingsFailure(AppFailureReason.readStats, cause: error, stackTrace: stackTrace),
        (database) async => 42,
      );

      expect(result.valueOrNull, 42);
    });

    test('Given no open session When an action runs Then the no-library failure is returned', () async {
      final result = await sut.withStorage(
        const SettingsFailure(AppFailureReason.noLibraryOpen),
        (error, stackTrace) => SettingsFailure(AppFailureReason.readStats, cause: error, stackTrace: stackTrace),
        (database) async => 1,
      );

      expect(result.failureOrNull?.reason, AppFailureReason.noLibraryOpen);
    });

    test('Given a storage exception When an action runs Then the mapped failure is returned', () async {
      final error = const StorageException('boom');
      await sut.ensureOpen('/photos');

      final result = await sut.withStorage(
        const SettingsFailure(AppFailureReason.noLibraryOpen),
        (error, stackTrace) => SettingsFailure(AppFailureReason.readStats, cause: error, stackTrace: stackTrace),
        (database) async => throw error,
      );

      expect(result.failureOrNull?.reason, AppFailureReason.readStats);
      final failure = result.failureOrNull!;
      expect(failure.cause, same(error));
      expect(failure.stackTrace, isNotNull);
    });
  });

  group('watchWithStorage', () {
    test('Given an open session When a watch emits Then every value is returned in order', () async {
      await sut.ensureOpen('/photos');

      final results = await sut
          .watchWithStorage(
            const SettingsFailure(AppFailureReason.noLibraryOpen),
            (error, stackTrace) => SettingsFailure(AppFailureReason.readStats, cause: error, stackTrace: stackTrace),
            (database) => Stream.fromIterable([1, 2]),
          )
          .toList();

      expect(results.map((result) => result.valueOrNull), [1, 2]);
    });

    test('Given no open session When a watch starts Then the no-library failure is returned', () async {
      final result = await sut
          .watchWithStorage(
            const SettingsFailure(AppFailureReason.noLibraryOpen),
            (error, stackTrace) => SettingsFailure(AppFailureReason.readStats, cause: error, stackTrace: stackTrace),
            (database) => const Stream<int>.empty(),
          )
          .first;

      expect(result.failureOrNull?.reason, AppFailureReason.noLibraryOpen);
    });

    test('Given a stream error When a watch starts Then the mapped failure is returned', () async {
      final error = const StorageException('boom');
      await sut.ensureOpen('/photos');

      final result = await sut
          .watchWithStorage(
            const SettingsFailure(AppFailureReason.noLibraryOpen),
            (error, stackTrace) => SettingsFailure(AppFailureReason.readStats, cause: error, stackTrace: stackTrace),
            (database) => Stream<int>.error(error),
          )
          .first;

      expect(result.failureOrNull?.reason, AppFailureReason.readStats);
      final failure = result.failureOrNull!;
      expect(failure.cause, same(error));
      expect(failure.stackTrace, isNotNull);
    });
  });

  group('log binding', () {
    late Directory library;
    late AppLog log;
    late LibrarySession session;

    setUp(() {
      library = Directory.systemTemp.createTempSync('phloreto-library-');
      log = AppLog(clock: () => DateTime.utc(2026, 12, 3));
      session = LibrarySession(openStorage: opener.call, log: log);
      addTearDown(() => library.deleteSync(recursive: true));
      addTearDown(session.close);
    });

    File logFile() => File('${library.path}/.phloreto/$appLogFileName');

    test('Given a folder is opened Then the log is written inside .phloreto', () async {
      await session.ensureOpen(library.path);

      expect(logFile().existsSync(), isTrue);
      expect(logFile().readAsStringSync(), contains('==='));
    });

    test('Given the library is closed Then later lines are not written to its log', () async {
      await session.ensureOpen(library.path);
      final written = logFile().lengthSync();

      await session.close();
      log.info('app', 'after close');

      expect(logFile().lengthSync(), written);
    });
  });
}
