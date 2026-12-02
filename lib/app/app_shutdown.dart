import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:phloreto/data/sources/library_session.dart';
import 'package:phloreto/domain/domain.dart';

/// Coordinates teardown of the app's long-lived services when the OS asks to quit.
///
/// The services are created by the provider container; this class only decides the order and tolerates failures.
///
/// Only cancelable exits (such as closing the last window) reach this code; a kill, force quit, crash or `exit()` bypasses it.
///
/// The sequence runs in dependency order and never throws:
/// a failing step is logged and the remaining steps still run.
/// It is safe to call [run] more than once; only the first call performs the teardown.
class AppShutdown {
  AppShutdown({
    required ScanService scan,
    required LibraryRepository library,
    required LibrarySession session,
    this.timeout = const Duration(seconds: 8),
  }) : _scan = scan,
       _library = library,
       _session = session;

  final ScanService _scan;
  final LibraryRepository _library;
  final LibrarySession _session;

  /// Upper bound for the whole sequence. A hung worker must not block quitting.
  final Duration timeout;

  Future<void>? _run;

  /// Runs the teardown once and returns when it is done or [timeout] elapses.
  Future<void> run() {
    return _run ??= _execute().timeout(
      timeout,
      onTimeout: () => debugPrint('[shutdown] Timed out after $timeout; quitting anyway.'),
    );
  }

  Future<void> _execute() async {
    // The scan uses both the library and the storage connection, so stop it first.
    await _attempt('stop the scan', _scan.dispose);
    await _attempt('stop the library', _library.dispose);
    await _attempt('close the library storage', _session.close);
  }

  Future<void> _attempt(String action, Future<void> Function() step) async {
    try {
      await step();
    } catch (error, stackTrace) {
      debugPrint('[shutdown] Could not $action: $error\n$stackTrace');
    }
  }
}
