import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/app/error_handlers.dart';
import 'package:phloreto/platform/app_log.dart';

void main() {
  late Directory root;
  late File logFile;
  late AppLog log;
  late FlutterExceptionHandler? previousOnError;
  late FlutterExceptionHandler previousPresentError;
  late bool Function(Object, StackTrace)? previousPlatformError;

  setUp(() {
    root = Directory.systemTemp.createTempSync('phloreto-handlers-');
    log = AppLog(clock: () => DateTime.utc(2026, 12, 3));
    log.bindDirectory('${root.path}/.phloreto');
    logFile = File('${root.path}/.phloreto/$appLogFileName');

    previousOnError = FlutterError.onError;
    previousPresentError = FlutterError.presentError;
    previousPlatformError = PlatformDispatcher.instance.onError;
    FlutterError.presentError = (_) {};

    addTearDown(() {
      FlutterError.onError = previousOnError;
      FlutterError.presentError = previousPresentError;
      PlatformDispatcher.instance.onError = previousPlatformError;
      root.deleteSync(recursive: true);
    });

    installErrorHandlers(log);
  });

  test('Given a framework error When it is reported Then the log records it', () {
    FlutterError.onError!(FlutterErrorDetails(exception: StateError('boom'), stack: StackTrace.fromString('trace')));

    final contents = logFile.readAsStringSync();
    expect(contents, contains('ERROR [flutter] Bad state: boom'));
    expect(contents, contains('stack: trace'));
  });

  test('Given an unhandled async error When it is reported Then the log records it and it is handled', () {
    final handled = PlatformDispatcher.instance.onError!(ArgumentError('bad'), StackTrace.fromString('trace'));

    expect(handled, isTrue);
    final contents = logFile.readAsStringSync();
    expect(contents, contains('ERROR [uncaught] Invalid argument(s): bad'));
    expect(contents, contains('stack: trace'));
  });
}
