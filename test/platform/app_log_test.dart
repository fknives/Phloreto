import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/platform/app_log.dart';

void main() {
  late Directory root;
  late String directoryPath;
  late File logFile;
  late AppLog sut;

  setUp(() {
    root = Directory.systemTemp.createTempSync('phloreto-log-');
    directoryPath = '${root.path}/.phloreto';
    logFile = File('$directoryPath/$appLogFileName');
    sut = AppLog(clock: () => DateTime.utc(2026, 12, 3, 14, 5, 12));
    addTearDown(() => root.deleteSync(recursive: true));
  });

  group('binding', () {
    test('Given lines before a library is open When it binds Then the lines are flushed', () {
      sut.info('app', 'starting');
      sut.error('uncaught', 'boom');

      sut.bindDirectory(directoryPath);

      final contents = logFile.readAsStringSync();
      expect(contents, contains('2 line(s) buffered'));
      expect(contents.indexOf('starting'), lessThan(contents.indexOf('boom')));
    });

    test('Given a bound folder When it binds again Then the header is written only once', () {
      sut.bindDirectory(directoryPath);
      sut.bindDirectory(directoryPath);

      expect('=== '.allMatches(logFile.readAsStringSync()).length, 1);
    });

    test('Given a path whose parent is missing Then it does not create the folder or throw', () {
      final missing = '${root.path}/missing/.phloreto';

      expect(() => sut.bindDirectory(missing), returnsNormally);
      expect(Directory('${root.path}/missing').existsSync(), isFalse);

      sut.info('app', 'kept');
      sut.bindDirectory(directoryPath);

      expect(logFile.readAsStringSync(), contains('kept'));
    });

    test('Given the log is unbound When it writes Then the line is buffered for the next folder', () {
      sut.bindDirectory(directoryPath);
      sut.info('app', 'before');
      final written = logFile.lengthSync();

      sut.unbind();
      sut.info('app', 'after');

      expect(logFile.lengthSync(), written);

      final other = '${root.path}/.phloreto-other';
      sut.bindDirectory(other);

      expect(File('$other/$appLogFileName').readAsStringSync(), contains('after'));
    });
  });

  group('lines', () {
    setUp(() => sut.bindDirectory(directoryPath));

    test('Given a bound log Then the header names the platform and Dart', () {
      final header = logFile.readAsLinesSync().first;

      expect(header, contains(Platform.operatingSystem));
      expect(header, contains(Platform.version));
      expect(header, startsWith('=== 2026-12-03T14:05:12.000Z'));
    });

    test('Given info Then the line carries the timestamp, level, tag and message', () {
      sut.info('app', 'hello');

      expect(logFile.readAsStringSync(), contains('2026-12-03T14:05:12.000Z INFO [app] hello'));
    });

    test('Given an error with a cause and stack Then both are written', () {
      sut.error('uncaught', 'boom', error: StateError('bad'), stackTrace: StackTrace.fromString('trace'));

      final contents = logFile.readAsStringSync();
      expect(contents, contains('ERROR [uncaught] boom'));
      expect(contents, contains('error: Bad state: bad'));
      expect(contents, contains('stack: trace'));
    });
  });

  group('buffer', () {
    test('Given more lines than the cap When it binds Then the newest lines survive', () {
      sut = AppLog(maxBufferedLines: 2, clock: () => DateTime.utc(2026, 12, 3));
      sut.info('app', 'alpha');
      sut.info('app', 'bravo');
      sut.info('app', 'charlie');

      sut.bindDirectory(directoryPath);

      final contents = logFile.readAsStringSync();
      expect(contents, isNot(contains('alpha')));
      expect(contents, contains('bravo'));
      expect(contents, contains('charlie'));
    });
  });

  group('rotation', () {
    test('Given the file is over the cap When it writes Then the previous contents move to .1', () {
      sut = AppLog(maxBytes: 10, clock: () => DateTime.utc(2026, 12, 3));
      sut.bindDirectory(directoryPath);

      sut.info('app', 'first');
      sut.info('app', 'second');

      expect(File('${logFile.path}.1').existsSync(), isTrue);
      expect(File('${logFile.path}.1').readAsStringSync(), contains('first'));
      expect(logFile.readAsStringSync(), contains('second'));
    });
  });
}
