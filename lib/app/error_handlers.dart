import 'package:flutter/foundation.dart';
import 'package:phloreto/platform/app_log.dart';

/// Writes framework errors and unhandled root-isolate errors to [log].
///
/// Returning true in onError marks the error handled.
void installErrorHandlers(AppLog log) {
  FlutterError.onError = (details) {
    log.error(
      'flutter',
      details.exceptionAsString(),
      error: details.exception,
      stackTrace: details.stack,
      context: details.context?.toDescription(),
    );
    FlutterError.presentError(details);
  };

  PlatformDispatcher.instance.onError = (error, stackTrace) {
    log.error('uncaught', error.toString(), error: error, stackTrace: stackTrace);
    debugPrint('Uncaught error: $error\n$stackTrace');
    return true;
  };
}
